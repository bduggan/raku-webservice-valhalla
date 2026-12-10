#!/usr/bin/env raku
use WebService::Valhalla;
use Log::Async <debug color cli>;

#| Print an isochrone GeoJSON for a lat/lon
sub MAIN(
  Str $latlon = '39.9526,-75.1652', #= "lat,lon"
  :$times = '10,20',                #= comma-separated minutes
  :$url = 'https://valhalla1.openstreetmap.de',
  :$costing = 'auto',
) {
  my ($lat, $lon) = $latlon.split(',');
  my \vh = WebService::Valhalla.new: :$url;
  put vh.isochrone: locations => [ %( :$lat, :$lon ), ], :raw,
                    time-minutes => $times.split(','), :$costing,
                    colors => <ff0000 00aa00 0000ff>;
}
