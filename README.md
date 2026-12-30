# Umappp - UMAP for Ruby

[![test](https://github.com/kojix2/ruby-umappp/actions/workflows/ci.yml/badge.svg)](https://github.com/kojix2/ruby-umappp/actions/workflows/ci.yml)
[![Gem Version](https://badge.fury.io/rb/umappp.svg)](https://badge.fury.io/rb/umappp)

🗺️ [Umappp](https://github.com/libscran/umappp) - Uniform Manifold Approximation and Projection - for Ruby

![image](https://user-images.githubusercontent.com/5798442/155692246-fa8e0fb0-33c2-4265-a1bf-228d4f80ebdb.png)

> Uniform Manifold Approximation and Projection (UMAP) is a dimension reduction technique that can be used for visualisation similarly to t-SNE, but also for general non-linear dimension reduction.
> ([original UMAP documentation](https://umap-learn.readthedocs.io/en/latest/index.html))

- Ruby Umappp is a wrapper library for [C++ Umappp library](https://github.com/libscran/umappp) created by Aaron Lun
- Compatible with [yaumap](https://github.com/LTLA/yaumap)
- Support [Numo::NArray Alternative](https://github.com/yoshoku/numo-narray-alt)

## Installation

```
gem install umappp
```

The gem requires Ruby 3.1 or later and a C++17 compiler.

See the [changelog][changelog] for release notes.

## Usage

`Umappp.run` takes a two-dimensional Ruby or Numo array with one observation
per row. It returns the embedding as a two-dimensional `Numo::SFloat` array.

```ruby
require "umappp"

data = Numo::SFloat.new(10, 784).rand # e.g. 10 images with 784 features

embedding = Umappp.run(data)

# Use a smaller minimum distance in the embedding
embedding = Umappp.run(data, min_dist: 0.05)
```

`Umappp.run` defaults to `method: :annoy` and `ndim: 2`. Use `:kmknn`
for KMKNN (`:vptree` is an alias). Call `Umappp.default_parameters` to
inspect the other defaults. Umappp calculates `a` and `b` from `spread`
and `min_dist` unless both coefficients are supplied as positive values.

### Thread settings

- `num_threads` controls neighbor search and similarity calculations.
- `num_threads_spectral` controls spectral initialization.
- `num_threads_optimize` controls layout optimization.

All three use one thread by default. `Umappp.default_parameters` reports `nil`
for `num_threads_optimize` so it can follow the legacy `parallel_optimization`
flag. When the flag is `true` and `num_threads_optimize` is omitted or `nil`,
optimization uses `num_threads`. An explicit thread count takes precedence.

```ruby
options = Umappp.default_parameters.merge(num_threads: 4, num_threads_optimize: 4)
embedding = Umappp.run(data, **options)
```

### Upgrading from 0.3.1

Version 0.4.0 follows C++ umappp v3.3.2, including `min_dist: 0.1` and
a fixed seed for random initialization. To use the 0.3.1 settings, leave
`a` and `b` automatic and pass these options.

```ruby
ndim = 2
embedding = Umappp.run(data, ndim: ndim, min_dist: 0.01, initialize_seed: data.shape[0] * ndim)
```

Add `num_threads_spectral: n` if your 0.3.1 call used `num_threads: n`
for spectral initialization. Final coordinates can differ across
versions even with matching settings and seeds.

## Development

```
git clone https://github.com/kojix2/ruby-umappp
cd ruby-umappp
bundle exec rake compile
bundle exec rake test
```

Refresh the bundled C++ headers from the release tags in `script/vendor.sh`.
The script requires Bash and Git. Gem installation compiles the bundled
headers locally.

```
./script/vendor.sh
```

### Ruby dependencies

- [Rice](https://github.com/ruby-rice/rice) for the C++ extension
- [Numo::NArray Alternative](https://github.com/yoshoku/numo-narray-alt) for numerical arrays
- [numo.hpp](https://github.com/ankane/numo.hpp) for the C++ interface to Numo

### Umappp dependencies

The gem bundles [Umappp](https://github.com/libscran/umappp), Eigen, and the
header-only libraries for spectral initialization, threading, and neighbor
search. The Ruby `:annoy` and `:kmknn` options use the Annoy and KMKNN
adapters, respectively. See `script/vendor.sh` for the release tags and
`vendor/licenses` for the upstream licenses.

## Contributing

Welcome!

    Do you need commit rights to my repository?
    Do you want to get admin rights and take over the project?
    If so, please feel free to contact us @kojix2.

## License

- As for the code I wrote, it is BSD 2-Clause (or MIT).
- The license of Umappp for C++ by Aaron Lun is BSD 2-Clause.
- The bundled C++ dependencies include their licenses in `vendor/licenses`.

[changelog]: https://github.com/kojix2/ruby-umappp/blob/main/CHANGELOG.md
