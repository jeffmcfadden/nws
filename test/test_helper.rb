require "bundler/setup"
require "minitest/autorun"
require "webmock/minitest"
require "nws"

class NWSTestCase < Minitest::Test
  def fixture_path(filename)
    File.join(File.dirname(__FILE__), "fixtures", filename)
  end

  def load_fixture(filename)
    File.read(fixture_path(filename))
  end

  def json_fixture(filename)
    JSON.parse(load_fixture(filename))
  end
end
