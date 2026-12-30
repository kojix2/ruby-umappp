# frozen_string_literal: true

require "test_helper"

class UmapppTest < Test::Unit::TestCase
  test "VERSION" do
    assert Umappp.const_defined?(:VERSION)
  end

  test "default_parameters" do
    params = Umappp.default_parameters
    assert_instance_of(Hash, params)

    expected_keys = %i[
      local_connectivity
      bandwidth
      mix_ratio
      spread
      min_dist
      a
      b
      repulsion_strength
      initialize
      initialize_seed
      num_epochs
      learning_rate
      negative_sample_rate
      num_neighbors
      seed
      num_threads
      num_threads_spectral
      num_threads_optimize
      parallel_optimization
    ]

    assert_equal expected_keys.sort, params.keys.map(&:to_sym).sort
    assert_equal 0.1, params[:min_dist]
    assert_equal 9_876_543_210, params[:initialize_seed]
    assert_nil params[:a]
    assert_nil params[:b]
    assert_nil params[:num_epochs]
    assert_equal false, params[:parallel_optimization]
    assert_equal 1, params[:num_threads_spectral]
    assert_nil params[:num_threads_optimize]
  end

  test "run" do
    embedding = Numo::SFloat.new(10, 10).rand
    r = assert_nothing_raised do
      Umappp.run(embedding)
    end
    assert_instance_of Numo::SFloat, r
    assert_equal [10, 2], r.shape
  end

  # Ensure that Umappp.run accepts various non-default options at once
  # (including threading-related params) without raising exceptions.
  test "run with various options" do
    embedding = Numo::SFloat.new(50, 10).rand

    assert_nothing_raised do
      Umappp.run(
        embedding,
        method: :vptree,              # default :annoy
        ndim: 3,                      # default 2
        num_threads: 4,               # default Umap::Defaults::num_threads
        parallel_optimization: true,  # default Umap::Defaults::parallel_optimization
        local_connectivity: 2.0,      # default Umap::Defaults::local_connectivity
        bandwidth: 1.5,               # default Umap::Defaults::bandwidth
        mix_ratio: 0.7,               # default Umap::Defaults::mix_ratio
        spread: 1.2,                  # default Umap::Defaults::spread
        min_dist: 0.05,               # default Umap::Defaults::min_dist
        a: 1.8956,                    # default Umap::Defaults::a
        b: 0.8006,                    # default Umap::Defaults::b
        repulsion_strength: 1.0,      # default Umap::Defaults::repulsion_strength
        initialize: :spectral,        # default Umap::Defaults::initialize
        num_epochs: 100,              # default Umap::Defaults::num_epochs
        learning_rate: 0.5,           # default Umap::Defaults::learning_rate
        negative_sample_rate: 10,     # default Umap::Defaults::negative_sample_rate
        num_neighbors: 30,            # default Umap::Defaults::num_neighbors
        seed: 123                     # default Umap::Defaults::seed
      )
    end
  end

  test "run with initialize as symbol" do
    embedding = Numo::SFloat.new(20, 5).rand

    assert_nothing_raised do
      Umappp.run(embedding, initialize: :spectral)
    end
  end

  test "kmknn and vptree select the same method" do
    data = [[0, 0], [0, 1], [1, 0], [2, 1], [5, 5]]
    expected = Umappp.run(data, method: :vptree, initialize: :random, seed: 123)

    assert_equal expected.to_a, Umappp.run(data, method: :kmknn, initialize: :random, seed: 123).to_a
    assert_equal expected.to_a, Umappp.run(data, method: "kmknn", initialize: :random, seed: 123).to_a
  end

  test "the namespaced initialization enum is the original enum" do
    data = [[0, 0], [0, 1], [1, 0]]
    expected = Umappp.run(data, initialize: ::InitMethod::RANDOM, num_epochs: 0)
    actual = Umappp.run(data, initialize: Umappp::InitMethod::RANDOM, num_epochs: 0)

    assert_same ::InitMethod, Umappp::InitMethod
    assert_instance_of Umappp::InitMethod, Umappp.default_parameters[:initialize]
    assert_equal expected.to_a, actual.to_a
  end

  test "spectral initialization falls back for small datasets" do
    data = [[0.0, 1.0], [2.0, 3.0]]

    random = Umappp.run(data, initialize: :random, num_epochs: 0)
    spectral = Umappp.run(data, initialize: :spectral, num_epochs: 0)
    spectral_only = Umappp.run(data, initialize: :spectral_only, num_epochs: 0)

    assert_equal random.to_a, spectral.to_a
    assert_equal [[0.0, 0.0], [0.0, 0.0]], spectral_only.to_a
  end

  test "automatic parameters accept their legacy sentinel values" do
    data = Numo::SFloat.new(20, 5).rand
    expected = Umappp.run(data, initialize: :random)
    legacy = Umappp.run(data, initialize: :random, a: 0, b: 0, num_epochs: -1)
    explicit = Umappp.run(data, **Umappp.default_parameters.merge(initialize: :random))

    assert_equal expected.to_a, legacy.to_a
    assert_equal expected.to_a, explicit.to_a
  end

  test "random initialization accepts an independent seed" do
    data = [[0, 0], [1, 0], [0, 1]]
    settings = { initialize: :random, num_epochs: 0 }
    default = Umappp.run(data, **settings)
    seeded = Umappp.run(data, **settings, initialize_seed: 9_876_543_210)
    legacy = Umappp.run(data, **settings, initialize_seed: data.size * 2)

    assert_equal default.to_a, seeded.to_a
    assert_not_equal default.to_a, legacy.to_a
    assert_equal default.to_a, Umappp.run(data, **settings, seed: 4321).to_a
  end

  test "phase-specific thread counts can override the legacy settings" do
    data = Numo::SFloat.new(20, 5).rand
    expected = Umappp.run(data)
    actual = Umappp.run(data,
                        num_threads: 4,
                        parallel_optimization: true,
                        num_threads_spectral: 1,
                        num_threads_optimize: 1)

    assert_equal expected.to_a, actual.to_a
  end

  test "the default options allow the legacy parallel optimization flag" do
    data = [[0, 0], [0, 1], [1, 0], [2, 1], [5, 5]]
    settings = { initialize: :random, num_epochs: 10, num_threads: 4, parallel_optimization: true }
    expected = Umappp.run(data, **settings)
    defaults = Umappp.default_parameters.merge(settings)

    assert_nil defaults[:num_threads_optimize]
    assert_equal expected.to_a, Umappp.run(data, **defaults).to_a
  end

  test "num_threads does not change the default spectral thread count" do
    size = 512
    data = Array.new(size) do |i|
      angle = i * 2.0 * Math::PI / size
      [Math.cos(angle), Math.sin(angle), 0.2 * Math.sin(angle * 3.0), 0.01 * Math.cos(i * 0.13)]
    end
    settings = { num_threads: 4, num_epochs: 0, initialize: :spectral }

    expected = Umappp.run(data, **settings, num_threads_spectral: 1)
    actual = Umappp.run(data, **settings)

    assert_equal expected.to_a, actual.to_a
  end

  test "run with invalid initialize symbol" do
    embedding = Numo::SFloat.new(20, 5).rand

    assert_raise(ArgumentError) do
      Umappp.run(embedding, initialize: :foo)
    end
  end

  test "one dimensional embedding" do
    embedding = Numo::SFloat.new(10).rand
    assert_raise(ArgumentError) do
      Umappp.run(embedding)
    end
  end

  test "empty embedding" do
    embedding = Numo::SFloat.new(0, 10)
    assert_raise(ArgumentError) do
      Umappp.run(embedding)
    end
  end

  test "unknown option" do
    embedding = Numo::SFloat.new(10, 10).rand
    assert_raise(ArgumentError) do
      Umappp.run(embedding, foo: 1)
    end
  end

  test "invalid method" do
    embedding = Numo::SFloat.new(10, 10).rand
    assert_raise(ArgumentError) do
      Umappp.run(embedding, method: :foo)
    end
  end

  test "invalid ndim" do
    embedding = Numo::SFloat.new(10, 10).rand
    assert_raise(RuntimeError) do
      Umappp.run(embedding, ndim: -1)
    end
  end
end
