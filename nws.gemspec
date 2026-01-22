require_relative "lib/nws/version"

Gem::Specification.new do |spec|
  spec.name          = "nws"
  spec.version       = NWS::VERSION
  spec.authors       = ["Jeff McFadden"]
  spec.email         = [""]

  spec.summary       = "Ruby client for the National Weather Service API"
  spec.description   = "A Ruby gem to access the publicly available National Weather Service (USA) APIs for returning condition and forecast data."
  spec.homepage      = "https://github.com/jeffmcfadden/nws"
  spec.license       = "Unlicense"
  spec.required_ruby_version = ">= 2.7.0"

  spec.files         = Dir["lib/**/*.rb", "bin/*", "README.md", "LICENSE"]
  spec.bindir        = "bin"
  spec.executables   = ["nws"]
  spec.require_paths = ["lib"]

  spec.add_development_dependency "minitest", "~> 5.0"
  spec.add_development_dependency "webmock", "~> 3.0"
  spec.add_development_dependency "rake", "~> 13.0"
end
