[![Actions Status](https://github.com/bduggan/raku-webservice-valhalla/actions/workflows/linux.yml/badge.svg)](https://github.com/bduggan/raku-webservice-valhalla/actions/workflows/linux.yml)
[![Actions Status](https://github.com/bduggan/raku-webservice-valhalla/actions/workflows/macos.yml/badge.svg)](https://github.com/bduggan/raku-webservice-valhalla/actions/workflows/macos.yml)

NAME
====

WebService::Valhalla - Interface to the Valhalla routing engine HTTP API

SYNOPSIS
========

    use WebService::Valhalla;

    my \v = WebService::Valhalla.new: url => 'https://valhalla1.openstreetmap.de';

    my @locations = %( lat => 39.95, lon => -75.16 ), %( lat => 40.71, lon => -74.00 );

    my $trip    = v.route(:@locations)<trip>;
    my $snapped = v.locate: :@locations;
    my $geojson = v.isochrone: locations => [ @locations[0], ], time-minutes => [10, 20];
    my $matrix  = v.sources-to-targets: sources => [ @locations[0], ], targets => [ @locations[1], ];
    say v.status;

    # any endpoint
    my $heights = v.request: 'height', %( shape => [ @locations[0], ] );

DESCRIPTION
===========

This is a thin wrapper around the [API](https://valhalla.github.io/valhalla/api/) for the [Valhalla](https://github.com/valhalla/valhalla) routing engine.

It has a generic `request` method, and convenient methods for many endpoints.

Pass `:raw` to get the raw response, otherwise the JSON is parsed.

Errors are soft failures.

Underscores are converted to dashes in the parameters (e.g. `:costing-options` is `costing_options`).

For debug output, add this to the top of a file:

    use Log::Async <debug>;

ATTRIBUTES
==========

  * `url` - base URL

METHODS
=======

status
------

    v.status: :$verbose, :$raw;

Send a request to `/status`. See [Status API](https://valhalla.github.io/valhalla/api/status/api-reference/).

request
-------

    v.request: $path, %payload, :$raw;

Send a generic request to `$path` e.g. `'/route'`)

route
-----

    v.route: :@locations, :$costing, :%costing-options, :$units, :$language, :%date-time, :$raw;

Get a route. See [Route API](https://valhalla.github.io/valhalla/api/route/api-reference/)

isochrone
---------

    v.isochrone: :@locations, :@time-minutes, :@colors, :$costing, :%costing-options,
                 :$denoise, :$generalize, :$polygons, :%date-time, :$raw;

Get an isochrone. See [Isochrone API](https://valhalla.github.io/valhalla/api/isochrone/api-reference/)

sources-to-targets
------------------

    v.sources-to-targets: :@sources, :@targets, :$costing, :%costing-options, :$units, :%date-time, :$raw;

Matrix of sources to targets, see [Matrix API](https://valhalla.github.io/valhalla/api/matrix/api-reference/)

locate
------

    v.locate: :@locations, :$costing, :$verbose, :$raw;

Snap locations to the road network. [Locate API](https://valhalla.github.io/valhalla/api/locate/api-reference/)

AUTHOR
======

Brian Duggan

