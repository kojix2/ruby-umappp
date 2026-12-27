/*
 * Uniform Manifold Approximation and Projection for Ruby
 * https://github.com/kojix2/ruby-umappp
 */

#include <algorithm>
#include <exception>
#include <memory>
#include <utility>
#include <vector>

// Parse knncolle before Ruby defines the LONG_LONG macro.
#include "umappp/umappp.hpp"
#include "knncolle_annoy/Annoy.hpp"
#include "knncolle_kmknn/Kmknn.hpp"

#include <rice/rice.hpp>
#include <rice/stl.hpp>
#include <ruby/thread.h>
#include "numo.hpp"

using namespace Rice;
using Float = float;
using SearchIndex = knncolle::Prebuilt<int, Float, Float>;

// Keep the enum exposed to Ruby, including the no-fallback spectral mode.
enum class InitMethod { SPECTRAL, SPECTRAL_ONLY, RANDOM, NONE };

struct UmapRunData
{
  const SearchIndex &index;
  umappp::Options options;
  int ndim;
  std::vector<Float> &embedding;
  std::exception_ptr error;
};

static void *umap_run_without_gvl(void *data)
{
  auto &run = *static_cast<UmapRunData *>(data);
  try
  {
    auto status = umappp::initialize(
        run.index, run.ndim, run.embedding.data(), std::move(run.options));
    status.run(run.embedding.data());
  }
  catch (...)
  {
    run.error = std::current_exception();
  }
  return nullptr;
}

static umappp::Options default_options()
{
  umappp::Options options;
  // The Ruby API used 0.01 before Umappp 3 changed its default to 0.1.
  options.min_dist = 0.01f;
  return options;
}

Hash umappp_default_parameters()
{
  const auto options = default_options();
  Hash defaults;
  defaults[Symbol("local_connectivity")] = options.local_connectivity;
  defaults[Symbol("bandwidth")] = options.bandwidth;
  defaults[Symbol("mix_ratio")] = options.mix_ratio;
  defaults[Symbol("spread")] = options.spread;
  defaults[Symbol("min_dist")] = options.min_dist;
  defaults[Symbol("a")] = options.a.value_or(0);
  defaults[Symbol("b")] = options.b.value_or(0);
  defaults[Symbol("repulsion_strength")] = options.repulsion_strength;
  defaults[Symbol("initialize")] = InitMethod::SPECTRAL;
  defaults[Symbol("num_epochs")] = options.num_epochs.value_or(-1);
  defaults[Symbol("learning_rate")] = options.learning_rate;
  defaults[Symbol("negative_sample_rate")] = options.negative_sample_rate;
  defaults[Symbol("num_neighbors")] = options.num_neighbors;
  defaults[Symbol("seed")] = options.optimize_seed;
  defaults[Symbol("num_threads")] = options.num_threads;
  defaults[Symbol("parallel_optimization")] = 0;
  return defaults;
}

template<typename T>
static T get_option(Hash &params, const char *name, T fallback)
{
  Symbol key(name);
  return RTEST(params.call("has_key?", key)) ? params.get<T>(key) : fallback;
}

Object umappp_run(Hash params, numo::SFloat data, int ndim, int nn_method)
{
  if (ndim < 1)
  {
    throw std::runtime_error("ndim is less than 1");
  }

  auto options = default_options();
  options.local_connectivity = get_option(params, "local_connectivity", options.local_connectivity);
  options.bandwidth = get_option(params, "bandwidth", options.bandwidth);
  options.mix_ratio = get_option(params, "mix_ratio", options.mix_ratio);
  options.spread = get_option(params, "spread", options.spread);
  options.min_dist = get_option(params, "min_dist", options.min_dist);
  options.repulsion_strength = get_option(params, "repulsion_strength", options.repulsion_strength);
  options.learning_rate = get_option(params, "learning_rate", options.learning_rate);
  options.negative_sample_rate = get_option(params, "negative_sample_rate", options.negative_sample_rate);
  options.num_neighbors = get_option(params, "num_neighbors", options.num_neighbors);
  options.num_threads = get_option(params, "num_threads", options.num_threads);
  if (options.num_threads < 1)
  {
    throw std::runtime_error("num_threads must be positive");
  }

  const auto seed = get_option<int>(params, "seed", options.optimize_seed);
  options.optimize_seed = seed;
  options.num_threads_spectral = options.num_threads;
  options.num_threads_optimize = get_option(params, "parallel_optimization", false) ? options.num_threads : 1;

  // Preserve the Ruby sentinels for automatic coefficients and epoch count.
  const auto a = get_option(params, "a", 0.0);
  const auto b = get_option(params, "b", 0.0);
  if (!(a <= 0 || b <= 0))
  {
    options.a = a;
    options.b = b;
  }
  const auto num_epochs = get_option(params, "num_epochs", -1);
  if (num_epochs >= 0)
  {
    options.num_epochs = num_epochs;
  }

  const auto *input = data.read_ptr();
  const auto nobs = sanisizer::cast<int>(data.shape(0));
  const auto nd = data.shape(1);
  if (nobs <= 0 || nd == 0)
  {
    throw std::runtime_error("number of observations and dimensions must be positive");
  }

  std::vector<Float> embedding(sanisizer::product<std::size_t>(nobs, ndim));
  options.initialize_seed = embedding.size();
  const auto initialize = get_option(params, "initialize", InitMethod::SPECTRAL);
  switch (initialize)
  {
    case InitMethod::SPECTRAL:
    case InitMethod::SPECTRAL_ONLY:
      options.initialize_random_on_spectral_fail = initialize == InitMethod::SPECTRAL;
      // Spectral initialization requires ndim + 1 singular vectors.
      if (ndim >= nobs)
      {
        options.initialize_method = options.initialize_random_on_spectral_fail
            ? umappp::InitializeMethod::RANDOM : umappp::InitializeMethod::NONE;
      }
      break;
    case InitMethod::RANDOM:
      options.initialize_method = umappp::InitializeMethod::RANDOM;
      break;
    case InitMethod::NONE:
      options.initialize_method = umappp::InitializeMethod::NONE;
      break;
  }

  // Both builders copy the input while the GVL protects the Numo array.
  const knncolle::SimpleMatrix<int, Float> matrix(nd, nobs, input);
  std::unique_ptr<SearchIndex> index;
  if (nn_method == 0)
  {
    index = knncolle_annoy::AnnoyBuilder<int, Float, Float, Annoy::Euclidean>().build_unique(matrix);
  }
  else if (nn_method == 1)
  {
    // Both :kmknn and the legacy :vptree name select this builder.
    auto distance = std::make_shared<knncolle::EuclideanDistance<Float, Float>>();
    index = knncolle_kmknn::KmknnBuilder<int, Float, Float>(distance, distance).build_unique(matrix);
  }
  else
  {
    throw std::runtime_error("unknown nearest neighbor method");
  }

  UmapRunData run_data{*index, std::move(options), ndim, embedding, {}};
  rb_thread_call_without_gvl(umap_run_without_gvl, &run_data, nullptr, nullptr);
  if (run_data.error)
  {
    std::rethrow_exception(run_data.error);
  }

  auto result = numo::SFloat({static_cast<std::size_t>(nobs), static_cast<std::size_t>(ndim)});
  std::copy(embedding.begin(), embedding.end(), result.write_ptr());
  return result;
}

extern "C" void Init_umappp()
{
  define_module("Umappp")
      .define_singleton_function("umappp_run", &umappp_run)
      .define_singleton_function("umappp_default_parameters", &umappp_default_parameters);

  define_enum<InitMethod>("InitMethod")
      .define_value("SPECTRAL", InitMethod::SPECTRAL)
      .define_value("SPECTRAL_ONLY", InitMethod::SPECTRAL_ONLY)
      .define_value("RANDOM", InitMethod::RANDOM)
      .define_value("NONE", InitMethod::NONE);
}
