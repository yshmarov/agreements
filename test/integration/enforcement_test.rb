# frozen_string_literal: true

require "test_helper"

class EnforcementTest < ActionDispatch::IntegrationTest
  test "redirects a pending GET and returns after acceptance" do
    user = create_user
    version = create_version

    get "/protected", params: { user_id: user.id }
    assert_redirected_to "/agreement"

    post "/agreement", params: { user_id: user.id, version_id: version.id }
    assert_redirected_to "/protected?user_id=#{user.id}"

    follow_redirect!
    assert_response :success
    assert_equal "protected", response.body
  end

  test "does not replay or remember a blocked mutation" do
    user = create_user
    version = create_version

    post "/protected", params: { user_id: user.id }
    assert_redirected_to "/agreement"

    post "/agreement", params: { user_id: user.id, version_id: version.id }
    assert_redirected_to "/protected?user_id=#{user.id}"
  end

  test "refuses pending non-HTML requests without redirecting" do
    user = create_user
    version = create_version

    get "/protected.json", params: { user_id: user.id }
    assert_response :forbidden

    Agreements.accept!("terms", **acceptance_attributes(version, subject: user))
    get "/protected.json", params: { user_id: user.id }
    assert_response :success
  end

  test "version: :any requires a first acceptance and lets earlier acceptors through" do
    user = create_user
    previous = create_version

    get "/first-acceptance", params: { user_id: user.id }
    assert_redirected_to "/agreement"

    Agreements.accept!("terms", **acceptance_attributes(previous, subject: user))
    create_version(version: "2026-09-01")

    get "/first-acceptance", params: { user_id: user.id }
    assert_response :success

    get "/protected", params: { user_id: user.id }
    assert_redirected_to "/agreement"
  end

  test "rejects unsafe stored return paths" do
    ["//attacker.example", "/\\attacker.example", "https://attacker.example/"].each do |path|
      get "/return-path", params: { path: path }

      assert_response :success
      assert_empty response.body, path
    end
  end

  test "does not isolate host controllers under the agreements namespace" do
    get "/namespaced"

    assert_redirected_to "/agreement"
  end
end
