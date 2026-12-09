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

    # any endpoint, with a payload as described in the Valhalla docs
    my $heights = v.request: 'height', %( shape => [ @locations[0], ] );

DESCRIPTION
===========

A thin wrapper around the [Valhalla API](https://valhalla.github.io/valhalla/api/).

Locations are always given as a list of hashes with `lat` and `lon` keys. Other keys (e.g. `type`, `heading`) are passed through to Valhalla.

Every method returns the parsed JSON response. Pass `:raw` to get the response body as a string instead. Requests that do not succeed return a `Failure`.

Named arguments use kebab-case and correspond to the snake_case parameters in the Valhalla docs (e.g. `:costing-options` is `costing_options`).

EXPORTS
=======

    use WebService::Valhalla 'vh';
    use WebService::Valhalla 'vh', '-debug';        # log to stderr
    use WebService::Valhalla 'vh', 'http://...';    # custom url

ATTRIBUTES
==========

  * `url` - base URL (default `https://valhalla1.openstreetmap.de`)

METHODS
=======

route
-----

    v.route: :@locations, :$costing, :%costing-options, :$units, :$language, :%date-time, :$raw;

Directions between two or more locations. The route is in `<trip> `. `:units` and `:language` are sent as `directions_options`. Defaults: `costing` is `auto`, `units` is `kilometers`.

[Route API](https://valhalla.github.io/valhalla/api/route/api-reference/)

isochrone
---------

    v.isochrone: :@locations, :@time-minutes, :@colors, :$costing, :%costing-options,
                 :$denoise, :$generalize, :$polygons, :%date-time, :$raw;

GeoJSON contours reachable within each of `:time-minutes`. `:colors` are hex colors without `#`, one per contour (cycled). Defaults: `costing` is `auto`, `denoise` is 1, `generalize` is 0, `polygons` is True, `date-time` is `%( type =` 0 )> (depart now).

[Isochrone API](https://valhalla.github.io/valhalla/api/isochrone/api-reference/)

sources-to-targets
------------------

    v.sources-to-targets: :@sources, :@targets, :$costing, :%costing-options, :$units, :%date-time, :$raw;

Travel time and distance matrix. The matrix is in `<sources_to_targets> `.

[Matrix API](https://valhalla.github.io/valhalla/api/matrix/api-reference/)

locate
------

    v.locate: :@locations, :$costing, :$verbose, :$raw;

Snap locations to the road network. Returns one result per location.

[Locate API](https://valhalla.github.io/valhalla/api/locate/api-reference/)

status
------

    v.status: :$verbose, :$raw;

Server version and available actions.

[Status API](https://valhalla.github.io/valhalla/api/status/api-reference/)

request
-------

    v.request: $path, %payload, :$raw;

POST `%payload` as JSON to `$path` (e.g. `'route'` or `'/route'`) and return the response. Use this for endpoints without a dedicated method.

