# frozen_string_literal: true

require "test_helper"
require "rails/generators/test_case"
require "generators/agreements/page/page_generator"

class PageGeneratorTest < Rails::Generators::TestCase
  tests Agreements::Generators::PageGenerator
  destination File.expand_path("../tmp/generator", __dir__)
  setup :prepare_destination

  setup do
    FileUtils.mkdir_p(File.join(destination_root, "config"))
    File.write(File.join(destination_root, "config/routes.rb"), "Rails.application.routes.draw do\nend\n")
  end

  test "creates a host-owned acceptance page for the agreement" do
    run_generator %w[user_terms]

    assert_file "app/controllers/user_terms_acceptances_controller.rb" do |controller|
      assert_includes controller, "class UserTermsAcceptancesController < ApplicationController"
      assert_includes controller, "skip_before_action :require_user_terms"
      assert_includes controller, 'Agreements.current_version("user_terms")'
      assert_includes controller, "actor: Current.user"
      assert_includes controller, 't("user_terms_acceptances.statement", default: @version.acceptance_statement)'
    end
    assert_file "app/views/user_terms_acceptances/show.html.erb" do |view|
      assert_includes view, "url: user_terms_acceptance_path"
      assert_includes view, "form.hidden_field :agreement_version_id, value: @version.id"
    end
    assert_file "config/locales/user_terms_acceptances.en.yml", /user_terms_acceptances:/
    assert_file "config/routes.rb", /resource :user_terms_acceptance, only: %i\[show create\]/
  end

  test "uses the host's current user expression" do
    run_generator %w[user_terms --current-user=current_user]

    assert_file "app/controllers/user_terms_acceptances_controller.rb", /actor: current_user,/
  end

  test "refuses an invalid agreement key" do
    error = capture(:stderr) { run_generator %w[User-Terms] }

    assert_includes error, "agreement_key may contain only"
    assert_no_directory "app/controllers"
  end
end
