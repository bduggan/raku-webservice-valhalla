#!/usr/bin/env raku
use JSON::Fast;
use Geo::Polyline;
use WebService::Valhalla;

#| Print the route between two lat/lon pairs as a GeoJSON LineString
sub MAIN(
  Str $from = '39.9526,-75.1652',     #= "lat,lon", default Philadelphia
  Str $to   = '40.7128,-74.0060',     #= "lat,lon", default New York
  :$url = 'https://valhalla1.openstreetmap.de',
  :$costing = 'auto',                 #= auto, bicycle, pedestrian, ...
  Bool :$debug,
) {
  my \vh = WebService::Valhalla.new: :$url;
  if $debug { vh.logger.send-to: $*ERR }

  my @locations = ($from, $to).map: -> $pair {
    my ($lat, $lon) = $pair.split(',');
    %( lat => +$lat, lon => +$lon );
  }

  my $trip = vh.route(:@locations, :$costing)<trip>;

  # Valhalla shapes are polyline6; decoded points are already [lon, lat]
  my @coordinates = $trip<legs>.map({ |polyline6-decode(.<shape>) });

  my %feature =
    type => 'Feature',
    properties => %(
      :$from, :$to, :$costing,
      km => $trip<summary><length>,
      minutes => $trip<summary><time> / 60,
    ),
    geometry => %( type => 'LineString', :@coordinates );

  put to-json %feature;
}
