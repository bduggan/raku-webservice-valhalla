#!/usr/bin/env raku
use WebService::Valhalla;

#| Print a travel time/distance matrix between sources and targets
sub MAIN(
  Str $sources = '39.9526,-75.1652',  #= "lat,lon" pairs separated by ';'
  Str $targets = '40.2206,-74.7597;39.7391,-75.5398', #= "lat,lon" pairs separated by ';'
  :$url = 'https://valhalla1.openstreetmap.de',
  :$costing = 'auto',                 #= auto, bicycle, pedestrian, ...
  :$units = 'kilometers',             #= kilometers or miles
  Bool :$debug,
) {
  my \vh = WebService::Valhalla.new: :$url;
  vh.logger.send-to: $*ERR if $debug;

  my sub locs($list) {
    $list.split(';').map: -> $pair {
      my ($lat, $lon) = $pair.split(',');
      %( lat => +$lat, lon => +$lon );
    }
  }

  my @sources = locs($sources);
  my @targets = locs($targets);

  my %res = vh.sources-to-targets: :@sources, :@targets, :$costing, :$units;

  say "targets: { @targets.map({ "<{ .<lat> },{ .<lon> }>" }).join(' ') }";
  for %res<sources_to_targets>.kv -> $i, @row {
    my $s = @sources[$i];
    say "from { $s<lat> },{ $s<lon> }:";
    for @row -> %c {
      say "  -> target { %c<to_index> }: { %c<distance>.round(0.1) } $units, "
        ~ "{ (%c<time> / 60).round(0.1) } minutes";
    }
  }
}
