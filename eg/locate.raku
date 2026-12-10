#!/usr/bin/env raku
use WebService::Valhalla;

#| Snap a lat/lon to the road network and print the edges found
sub MAIN(
  Str $latlon = '39.9526,-75.1652', #= "lat,lon"
  :$url = 'https://valhalla1.openstreetmap.de'
) {
  my ($lat, $lon) = $latlon.split(',');
  my \vh = WebService::Valhalla.new: :$url;
  for vh.locate(locations => [ %( :$lat, :$lon ), ]).list {
    say "input: { .<input_lat> }, { .<input_lon> }";
    say "  way { .<way_id> } at { .<correlated_lat> }, { .<correlated_lon> } ({ .<side_of_street> })" for .<edges><>;
  }
}
