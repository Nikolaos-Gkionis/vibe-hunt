require "test_helper"

class VibeCheckTest < ActiveSupport::TestCase
  test "rejects loopback targets" do
    result = VibeCheck.run("http://127.0.0.1")
    assert_not result.ok
    assert_includes result.error.to_s.downcase, "non-public"
  end
end
