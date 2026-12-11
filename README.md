[![Actions Status](https://github.com/bduggan/raku-webservice-valhalla/actions/workflows/linux.yml/badge.svg)](https://github.com/bduggan/raku-webservice-valhalla/actions/workflows/linux.yml)
[![Actions Status](https://github.com/bduggan/raku-webservice-valhalla/actions/workflows/macos.yml/badge.svg)](https://github.com/bduggan/raku-webservice-valhalla/actions/workflows/macos.yml)

NAME
====

WebService::Valhalla - Interface to the Valhalla routing engine HTTP API

SYNOPSIS
========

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

DESCRIPTION
===========

This is a thin wrapper around the [API](https://valhalla.github.io/valhalla/api/) for the [Valhalla](https://github.com/valhalla/valhalla) routing engine.

It has a generic `request` method, and convenient methods for many endpoints. The complete parameter list is on the valhalla website, but we use dashes instead of underscores to be more raku-ish. (e.g. `:costing-options` is `costing_options`).

For all of the routes: pass `:raw` to get the raw response (instead of parsing the json).

Errors are soft failures, and throw an `X::WebService::Valhalla::Exception` object which has these attributes:

    error
    error_code
    status
    status_code

The first two are valhalla-specific, the second two relate to the HTTP request.

For debug output, add this to the top of a file:

    use Log::Async <debug>;

METHODS
=======

new
===

Constructor, the `url` attribute sets the valhalla endpoint. To build an object when using this module, send a hash as the second argument, and it will be passed to the constructor, i.e.

    use WebService::Valhalla 'vh', { url => 'https://valhalla1.openstreetmap.de' };

is the same as

    use WebService::Valhalla;
    my \vh = WebService::Valhalla.new: url => 'https://valhalla1.openstreetmap.de';

request
-------

    v.request: $path, %payload, :$raw;
    my $heights = v.request: 'height', %( shape => [ %( lat => 40.7484, lon => -73.9857 ), ] );

Send a generic request to `$path` e.g. `'/route'`)

status
------

    v.status: :$verbose, :$raw;
    my $s = v.status: :verbose;

Get the status of the server. See [Status API](https://valhalla.github.io/valhalla/api/status/api-reference/).

route
-----

    v.route: :@locations, :$costing, :%costing-options, :$units, :$language, :%date-time, :$raw;
    my @locations = %( lat => 40.7484, lon => -73.9857 ),   # Empire State Building
                    %( lat => 40.7061, lon => -73.9969 );   # Brooklyn Bridge
    my $r = v.route: :@locations, costing => 'bicycle', units => 'miles';
    say $r<trip><summary><length>;

Get a route. See [Route API](https://valhalla.github.io/valhalla/api/route/api-reference/)

isochrone
---------

    v.isochrone: :@locations, :@time-minutes, :@colors, :$costing, :%costing-options,
                 :$denoise, :$generalize, :$polygons, :%date-time, :$raw;
    my $geojson = v.isochrone: locations => [ %( lat => 40.7484, lon => -73.9857 ), ],
                               time-minutes => [10, 20], colors => <ff0000 0000ff>;

Get an isochrone. See [Isochrone API](https://valhalla.github.io/valhalla/api/isochrone/api-reference/)

sources-to-targets
------------------

    v.sources-to-targets: :@sources, :@targets, :$costing, :%costing-options, :$units, :%date-time, :$raw;
    my $m = v.sources-to-targets:
              sources => [ %( lat => 40.7484, lon => -73.9857 ), ],
              targets => [ %( lat => 40.7061, lon => -73.9969 ), %( lat => 40.6602, lon => -73.9690 ) ];
    say $m<sources_to_targets>[0][1]<time>;   # seconds to Prospect Park

Get a matrix of routes, times and distance from sources to targets, see [Matrix API](https://valhalla.github.io/valhalla/api/matrix/api-reference/)

locate
------

    v.locate: :@locations, :$costing, :$verbose, :$raw;
    my @snapped = v.locate: locations => [ %( lat => 40.7484, lon => -73.9857 ), ];
    say @snapped[0]<edges>[0]<way_id>;

Snap locations to the road network. [Locate API](https://valhalla.github.io/valhalla/api/locate/api-reference/)

EXAMPLES
========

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

For more examples look in the [eg/](https://github.com/bduggan/raku-webservice-valhalla/tree/main/eg) directory.

AUTHOR
======

Brian Duggan

