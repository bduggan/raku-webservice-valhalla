#!raku

class X::WebService::Valhalla::Exception is Exception {
  has $.error;
  has $.error_code;
  has $.status;
  has $.status_code;
  method message {
    my $message = "$.status ($.status_code)";
    $message ~= ", error: $_" with $.error;
    $message ~= " (code $_)" with $.error_code;
    $message
  }
  method Str { self.message }
}

class WebService::Valhalla {

use HTTP::Tiny;
use Log::Async;
use JSON::Fast;

logger.untapped-ok = True;

has Str:D $.url is required;

has $.ua = HTTP::Tiny.new: agent => 'Raku WebService::Valhalla',
                           default-headers => %( :content-type<application/json>, :accept<application/json> );

method request($path, %payload = %(), Bool :$raw) {
  my $url = $.url ~ '/' ~ $path.subst: /^'/'/;
  my $content = to-json %payload, :!pretty;
  debug "POST $url";
  my $start = now;
  my $response = $.ua.post: $url, :$content;
  debug "time taken: { now - $start } seconds";
  my $body = $response<content>.decode;
  unless $response<status> == 200 {
    warning "request failed $response<status> $response<reason> $body";
    my %e = (try from-json $body) // %( error => $body );
    %e<status>      //= $response<reason>;
    %e<status_code> //= $response<status>;
    fail X::WebService::Valhalla::Exception.new( |%e );
  }
  $raw ?? $body !! from-json $body;
}

method isochrone(
  :@locations!,
  :@time-minutes!,
  :@colors,                 # hex colors without '#', one per contour (cycled)
  :$costing = 'auto',
  :%costing-options,
  :$denoise = 1,
  :$generalize = 0,
  Bool :$polygons = True,
  :%date-time = %( type => 0 ),
  Bool :$raw
) {
  my @contours = @time-minutes.kv.map: -> $i, $t {
    %( time => +$t, |( color => @colors[ $i % @colors ] if @colors ) )
  }
  self.request: 'isochrone', :$raw, %(
    :@locations, :@contours, :$costing, :$denoise, :$generalize, :$polygons,
    |( costing_options => %costing-options if %costing-options ),
    |( date_time => %date-time if %date-time ),
  );
}

method route(
  :@locations!,
  :$costing = 'auto',
  :%costing-options,
  :$units = 'kilometers',
  :$language,
  :%date-time,
  Bool :$raw
) {
  self.request: 'route', :$raw, %(
    :@locations, :$costing,
    directions_options => %( :$units, |( :$language with $language ) ),
    |( costing_options => %costing-options if %costing-options ),
    |( date_time => %date-time if %date-time ),
  );
}

method sources-to-targets(
  :@sources!,
  :@targets!,
  :$costing = 'auto',
  :%costing-options,
  :$units = 'kilometers',
  :%date-time,
  Bool :$raw
) {
  self.request: 'sources_to_targets', :$raw, %(
    :@sources, :@targets, :$costing, :$units,
    |( costing_options => %costing-options if %costing-options ),
    |( date_time => %date-time if %date-time ),
  );
}

method locate(:@locations!, :$costing = 'auto', Bool :$verbose, Bool :$raw) {
  self.request: 'locate', :$raw, %(
    :@locations, :$costing, |( :verbose if $verbose ),
  );
}

method status(Bool :$verbose, Bool :$raw) {
  self.request: 'status', :$raw, %( |( :verbose if $verbose ) );
}

=begin pod

=head1 NAME

WebService::Valhalla - Interface to the Valhalla routing engine HTTP API

=head1 SYNOPSIS

  use WebService::Valhalla 'vh', { url => 'https://valhalla1.openstreetmap.de' };

  my @locations = %( lat => 39.95, lon => -75.16 ), %( lat => 40.71, lon => -74.00 );

  my $trip    = v.route(:@locations)<trip>;
  my $snapped = v.locate: :@locations;
  my $geojson = v.isochrone: locations => [ @locations[0], ], time-minutes => [10, 20];
  my $matrix  = v.sources-to-targets: sources => [ @locations[0], ], targets => [ @locations[1], ];
  say v.status;

  # any endpoint
  my $heights = v.request: 'height', %( shape => [ @locations[0], ] );

  # Handle failures
  my $route = vh.route: :@locations, costing => 'auto' orelse say .exception;
  say $route<trip><summary>;

  # or catch exceptions
  my $route = try vh.route: :@locations, costing => 'auto';
  say .error with $!;

=head1 DESCRIPTION

This is a thin wrapper around the L<API|https://valhalla.github.io/valhalla/api/> for the
L<Valhalla|https://github.com/valhalla/valhalla> routing engine.

It has a generic C<request> method, and convenient methods for many endpoints. The
complete parameter list is on the valhalla website, but we use dashes instead of
underscores to be more raku-ish. (e.g. C<:costing-options> is C<costing_options>).

For all of the routes: pass C<:raw> to get the raw response (instead of parsing the json).

Errors are soft failures, and throw an C<X::WebService::Valhalla::Exception> object
which has these attributes:

  error
  error_code
  status
  status_code

The first two are valhalla-specific, the second two relate to the HTTP request.

For debug output, add this to the top of a file:

  use Log::Async <debug>;

=head1 METHODS

=head1 new

Constructor, the `url` attribute sets the valhalla endpoint.  To build an object when
using this module, send a hash as the second argument, and it will be passed to the
constructor, i.e.
  
  use WebService::Valhalla 'vh', { url => 'https://valhalla1.openstreetmap.de' };

is the same as

  use WebService::Valhalla;
  my \vh = WebService::Valhalla.new: url => 'https://valhalla1.openstreetmap.de';

=head2 request

  v.request: $path, %payload, :$raw;
  my $heights = v.request: 'height', %( shape => [ %( lat => 40.7484, lon => -73.9857 ), ] );

Send a generic request to C<$path> e.g. C<'/route'>)

=head2 status

  v.status: :$verbose, :$raw;
  my $s = v.status: :verbose;

Get the status of the server. See L<Status API|https://valhalla.github.io/valhalla/api/status/api-reference/>.

=head2 route

  v.route: :@locations, :$costing, :%costing-options, :$units, :$language, :%date-time, :$raw;
  my @locations = %( lat => 40.7484, lon => -73.9857 ),   # Empire State Building
                  %( lat => 40.7061, lon => -73.9969 );   # Brooklyn Bridge
  my $r = v.route: :@locations, costing => 'bicycle', units => 'miles';
  say $r<trip><summary><length>;

Get a route. See L<Route API|https://valhalla.github.io/valhalla/api/route/api-reference/>

=head2 isochrone

  v.isochrone: :@locations, :@time-minutes, :@colors, :$costing, :%costing-options,
               :$denoise, :$generalize, :$polygons, :%date-time, :$raw;
  my $geojson = v.isochrone: locations => [ %( lat => 40.7484, lon => -73.9857 ), ],
                             time-minutes => [10, 20], colors => <ff0000 0000ff>;

Get an isochrone.  See L<Isochrone API|https://valhalla.github.io/valhalla/api/isochrone/api-reference/>

=head2 sources-to-targets

  v.sources-to-targets: :@sources, :@targets, :$costing, :%costing-options, :$units, :%date-time, :$raw;
  my $m = v.sources-to-targets:
            sources => [ %( lat => 40.7484, lon => -73.9857 ), ],
            targets => [ %( lat => 40.7061, lon => -73.9969 ), %( lat => 40.6602, lon => -73.9690 ) ];
  say $m<sources_to_targets>[0][1]<time>;   # seconds to Prospect Park

Get a matrix of routes, times and distance from sources to targets, see L<Matrix API|https://valhalla.github.io/valhalla/api/matrix/api-reference/>

=head2 locate

  v.locate: :@locations, :$costing, :$verbose, :$raw;
  my @snapped = v.locate: locations => [ %( lat => 40.7484, lon => -73.9857 ), ];
  say @snapped[0]<edges>[0]<way_id>;

Snap locations to the road network. L<Locate API|https://valhalla.github.io/valhalla/api/locate/api-reference/>

=head1 EXAMPLES

  use WebService::Valhalla;
  my \vh = WebService::Valhalla.new: url => 'https://valhalla1.openstreetmap.de';
  my @locations = %( lat => 39.95, lon => -75.16 ), %( lat => 40.71, lon => -74.00 );
  my $res = vh.route: :@locations, costing => 'auto', units => 'miles';
  for $res<trip><legs> -> $leg {
    say "Leg from { $leg<summary> }";
    for $leg<maneuvers> -> $man {
        say "  { $man<narrative> } ({ $man<length> } miles)";
    }
  }

For more examples look in the L<eg/|https://github.com/bduggan/raku-webservice-valhalla/tree/main/eg> directory.

=head1 AUTHOR

Brian Duggan

=end pod

}

sub EXPORT($name = Nil, $args = Nil) {
  return %( ) without $name;
  my $obj = WebService::Valhalla.new(|%$args);
  %( $name => $obj );
}
