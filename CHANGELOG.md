# Changelog

## 0.4.0

### Changed

- Updated the bundled C++ umappp to [v3.3.2](https://github.com/libscran/umappp/releases/tag/v3.3.2) along with its native dependencies, including Eigen 5.0.1.
- Adopted the upstream `min_dist: 0.1` and fixed random initialization seed of `9_876_543_210`. This seed also applies to the random fallback from spectral initialization. The `seed` keyword continues to control layout optimization. Final embedding coordinates can differ from 0.3.1 even with matching settings.
- Separated spectral initialization from `num_threads`. It defaults to one thread. All thread counts must be positive.
- Changed `Umappp.default_parameters` to report `nil` for automatic `a`, `b`, and `num_epochs`, and `false` for `parallel_optimization`. Earlier sentinel values for automatic selection are still accepted by `run`.
- Raised the minimum Ruby version to 3.1 and the minimum Rice version to 4.8.

### Added

- Added `method: :kmknn` for the KMKNN search already available as `:vptree`, which remains an alias.
- Exposed the initialization enum as `Umappp::InitMethod` while keeping `::InitMethod` available.
- Added `initialize_seed`, `num_threads_spectral`, and `num_threads_optimize` as options. An explicit thread count for `num_threads_optimize` takes precedence over the legacy `parallel_optimization` flag. The default parameters report `nil` for `num_threads_optimize` so callers can merge in the legacy flag.

### Fixed

- When the requested output dimensions are at least the number of observations, `:spectral` falls back to random initialization and `:spectral_only` starts from zero coordinates.

See [Upgrading from 0.3.1](README.md#upgrading-from-031) for migration examples.

## [0.3.1](https://github.com/kojix2/ruby-umappp/compare/v0.3.0...v0.3.1) (2026-05-12)

- Updated the gem version. Library behavior matches the 0.3.0 tag.

## [0.3.0](https://github.com/kojix2/ruby-umappp/compare/v0.2.4...v0.3.0) (2026-05-12)

- Switched to `numo-narray-alt`.
- Fixed the Numo library check on Windows and protected the bundled Eigen Core header from `rake clean`.

Earlier versions are listed in the [repository tags](https://github.com/kojix2/ruby-umappp/tags).
