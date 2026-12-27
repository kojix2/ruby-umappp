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

- Building the gem requires a C++17 compiler.

## Usage

This Gem provides the module `Umappp` and its singular method `Umappp.run()`. The first argument of `Umappp.run()` is a two-dimensional Ruby array or a two-dimensional Numo array. [Numo::NArray Alternative](https://github.com/yoshoku/numo-narray-alt) is a library for performing N-dimensional array computing like NumPy. The argument is converted to `Numo::SFloat`. SFloat is a single precision floating point number type of Numo::NArray.

```ruby
# Original high-dimensional data as two-dimensional Ruby array or Numo array
data = Numo::SFloat.new(10, 784).rand # e.g. 10 images with 784 features

# Returns low-dimensional embedding as Numo::SFloat
embedding = Umappp.run(data)

# Run with parameters
embedding = Umappp.run(data, num_threads: 8, a: 1.8956, b: 0.8006)
```

`Umappp.default_parameters` reports the defaults for the bundled C++ library.
As of gem version 0.4.0, the default `min_dist` is `0.1` and random
initialization uses the upstream fixed seed. To use the previous settings,
set `min_dist: 0.01` and `initialize_seed: nobs * ndim`, where `nobs` is the
number of input rows and `ndim` is the number of output dimensions. Embedding
coordinates can change across Umappp versions even with fixed seeds.

| parameters           | default value                      |
| -------------------- | ---------------------------------- |
| method               | `:annoy`                           |
| ndim                 | 2                                  |
| local_connectivity   | 1.0                                |
| bandwidth            | 1                                  |
| mix_ratio            | 1                                  |
| spread               | 1                                  |
| min_dist             | 0.1                                |
| a                    | `nil` (automatic)                  |
| b                    | `nil` (automatic)                  |
| repulsion_strength   | 1                                  |
| initialize           | Umappp::InitMethod::SPECTRAL       |
| initialize_seed      | 9,876,543,210                       |
| num_epochs           | `nil` (automatic)                  |
| learning_rate        | 1                                  |
| negative_sample_rate | 5                                  |
| num_neighbors        | 15                                 |
| seed                 | 1,234,567,890 (layout optimization) |
| num_threads          | 1                                  |
| num_threads_spectral | 1                                  |
| num_threads_optimize | 1                                  |
| parallel_optimization | false                             |

For `method`, use `:annoy` or `:kmknn`. The legacy `:vptree` name is
an alias for `:kmknn`.

For `initialize`, use `:spectral`, `:spectral_only`, `:random`, `:none`, or
a `Umappp::InitMethod` value. The top-level `::InitMethod` is an alias for
the same enum.

For automatic parameter selection, `nil` is the default for `a`, `b`, and
`num_epochs`. Non-positive `a` or `b` and negative `num_epochs` also request
automatic selection.

`num_threads_spectral` defaults to `1` independently of `num_threads`.
`num_threads_optimize` controls layout optimization. If omitted, the legacy
`parallel_optimization: true` setting uses `num_threads` for layout optimization.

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
