#!/usr/bin/env raku
use WebService::Valhalla;

#| Print driving directions between two lat/lon pairs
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
  my $sum = $trip<summary>;
  say "$from -> $to";
  say "{ $sum<length>.round(0.1) } km, { ($sum<time> / 60).round(0.1) } minutes";
  for $trip<legs>[0]<maneuvers><> {
    say "  { .<instruction> } ({ .<length>.round(0.1) } km)";
  }
}
