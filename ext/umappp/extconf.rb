# frozen_string_literal: true

require "mkmf-rice"
require "numo/narray"

vendor = File.expand_path("../../vendor", __dir__)

if RbConfig::CONFIG["host_os"].match?(/linux|bsd/)
  $CXXFLAGS += " -pthread"
  $LDFLAGS += " -pthread"
end

# numo-narray-alt
numo = File.join(Gem.loaded_specs["numo-narray-alt"].require_path, "numo")
abort "Numo header not found" unless find_header("numo/narray.h", numo)
if Gem.win_platform?
  narray_lib_dirs = [numo, File.join(numo, "narray")]
  abort "Numo library not found" unless find_library("narray", nil, *narray_lib_dirs)
end

dir_config "umap", vendor, vendor

create_makefile("umappp/umappp")
