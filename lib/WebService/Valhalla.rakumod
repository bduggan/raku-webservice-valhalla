#!raku

class WebService::Valhalla {

use HTTP::Tiny;
use Log::Async;
use JSON::Fast;

logger.untapped-ok = True;

has $.url = 'https://valhalla1.openstreetmap.de';
has $.ua = HTTP::Tiny.new: agent => 'Raku WebService::Valhalla',
                           default-headers => %( :content-type<application/json>, :accept<application/json> );
has $.logger = logger;

method request($path, %payload = %(), Bool :$raw) {
  my $url = $.url ~ '/' ~ $path.subst: /^'/'/;
  my $content = to-json %payload, :!pretty;
  trace "POST $url";
  debug "curl -X POST -H 'Content-Type: application/json' -H 'Accept: application/json' --data '$content' '$url'";
  my $start = now;
  my $response = $.ua.post: $url, :$content;
  debug "time taken: { now - $start } seconds";
  my $body = $response<content>.decode;
  fail "Request failed: $response<status> $response<reason> $body" unless $response<status> == 200;
  $raw ?? $body !! from-json $body;
}

# Coordinates often arrive as strings (e.g. from the command line); Valhalla wants numbers.
sub locs(@locations) {
  @locations.map: { %( |$_, lat => +.<lat>, lon => +.<lon> ) }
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
    locations => locs(@locations), :@contours, :$costing, :$denoise, :$generalize, :$polygons,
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
    locations => locs(@locations), :$costing,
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
    sources => locs(@sources), targets => locs(@targets), :$costing, :$units,
    |( costing_options => %costing-options if %costing-options ),
    |( date_time => %date-time if %date-time ),
  );
}

method locate(:@locations!, :$costing = 'auto', Bool :$verbose, Bool :$raw) {
  self.request: 'locate', :$raw, %(
    locations => locs(@locations), :$costing, |( :verbose if $verbose ),
  );
}

method status(Bool :$verbose, Bool :$raw) {
  self.request: 'status', :$raw, %( |( :verbose if $verbose ) );
}

=begin pod

=head1 NAME

WebService::Valhalla - Interface to the Valhalla routing engine HTTP API

=head1 SYNOPSIS

  use WebService::Valhalla;

  my \v = WebService::Valhalla.new: url => 'https://valhalla1.openstreetmap.de';

  my @locations = %( lat => 39.95, lon => -75.16 ), %( lat => 40.71, lon => -74.00 );

  my $trip    = v.route(:@locations)<trip>;
  my $snapped = v.locate: :@locations;
  my $geojson = v.isochrone: locations => [ @locations[0], ], time-minutes => [10, 20];
  my $matrix  = v.sources-to-targets: sources => [ @locations[0], ], targets => [ @locations[1], ];
  say v.status;

  # any endpoint, with a payload as described in the Valhalla docs
  my $heights = v.request: 'height', %( shape => [ @locations[0], ] );

=head1 DESCRIPTION

A thin wrapper around the L<Valhalla API|https://valhalla.github.io/valhalla/api/>.

Locations are always given as a list of hashes with C<lat> and C<lon> keys.
Other keys (e.g. C<type>, C<heading>) are passed through to Valhalla.

Every method returns the parsed JSON response.  Pass C<:raw> to get the
response body as a string instead.  Requests that do not succeed return a
C<Failure>.

Named arguments use kebab-case and correspond to the snake_case
parameters in the Valhalla docs (e.g. C<:costing-options> is C<costing_options>).

=head1 EXPORTS

  use WebService::Valhalla 'vh';
  use WebService::Valhalla 'vh', '-debug';        # log to stderr
  use WebService::Valhalla 'vh', 'http://...';    # custom url

=head1 ATTRIBUTES

=item C<url> - base URL (default C<https://valhalla1.openstreetmap.de>)

=head1 METHODS

=head2 route

  v.route: :@locations, :$costing, :%costing-options, :$units, :$language, :%date-time, :$raw;

Directions between two or more locations.  The route is in C<< <trip> >>.
C<:units> and C<:language> are sent as C<directions_options>.
Defaults: C<costing> is C<auto>, C<units> is C<kilometers>.

L<Route API|https://valhalla.github.io/valhalla/api/route/api-reference/>

=head2 isochrone

  v.isochrone: :@locations, :@time-minutes, :@colors, :$costing, :%costing-options,
               :$denoise, :$generalize, :$polygons, :%date-time, :$raw;

GeoJSON contours reachable within each of C<:time-minutes>.  C<:colors> are
hex colors without C<#>, one per contour (cycled).  Defaults: C<costing> is C<auto>,
C<denoise> is 1, C<generalize> is 0, C<polygons> is True, C<date-time> is C<%( type => 0 )>
(depart now).

L<Isochrone API|https://valhalla.github.io/valhalla/api/isochrone/api-reference/>

=head2 sources-to-targets

  v.sources-to-targets: :@sources, :@targets, :$costing, :%costing-options, :$units, :%date-time, :$raw;

Travel time and distance matrix.  The matrix is in C<< <sources_to_targets> >>.

L<Matrix API|https://valhalla.github.io/valhalla/api/matrix/api-reference/>

=head2 locate

  v.locate: :@locations, :$costing, :$verbose, :$raw;

Snap locations to the road network.  Returns one result per location.

L<Locate API|https://valhalla.github.io/valhalla/api/locate/api-reference/>

=head2 status

  v.status: :$verbose, :$raw;

Server version and available actions.

L<Status API|https://valhalla.github.io/valhalla/api/status/api-reference/>

=head2 request

  v.request: $path, %payload, :$raw;

POST C<%payload> as JSON to C<$path> (e.g. C<'route'> or C<'/route'>) and
return the response.  Use this for endpoints without a dedicated method.

=end pod

}

sub EXPORT($name = Nil, *@args) {
  return %( ) without $name;
  my $url = @args.first(* ~~ /^http/);
  my $obj = $url ?? WebService::Valhalla.new(:$url) !! WebService::Valhalla.new;
  $obj.logger.send-to: $*ERR if @args.first: * eq '-debug';
  %( $name => $obj );
}
