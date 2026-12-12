# frozen_string_literal: true

require "rails/generators"

module Agreements
  module Generators
    class PageGenerator < Rails::Generators::Base
      source_root File.expand_path("templates", __dir__)
      desc "Creates an acceptance page for one agreement: controller, view, route and English copy. " \
           "The files belong to your app; edit them freely."

      argument :agreement_key, type: :string, banner: "agreement_key"
      class_option :current_user, type: :string, default: "Current.user",
                                  desc: "Expression for the signed-in user, such as current_user"

      def check_agreement_key
        return if agreement_key.match?(/\A[a-z0-9_]+\z/)

        raise Thor::Error, "agreement_key may contain only a-z, 0-9 and _, for example user_terms"
      end

      def create_controller
        template "controller.rb.tt", "app/controllers/#{plural_name}_controller.rb"
      end

      def create_view
        template "show.html.erb.tt", "app/views/#{plural_name}/show.html.erb"
      end

      def create_locale
        template "locale.en.yml.tt", "config/locales/#{plural_name}.en.yml"
      end

      def add_route
        route "resource :#{singular_name}, only: %i[show create]"
      end

      def show_next_step
        say "\nNext, require acceptance in ApplicationController:\n\n", :green
        say <<~RUBY.gsub(/^(?=.)/, "  ")
          include Agreements::Enforcement

          before_action :#{require_method}, if: -> { #{current_user} }

          private

          def #{require_method}
            require_agreement("#{agreement_key}", subject: #{current_user}, location: main_app.#{singular_name}_path)
          end
        RUBY
        say "\nWith more than one agreement, each acceptance page must also skip the checks of the " \
            "agreements after it. Otherwise the pages redirect to each other."
      end

      private

      def singular_name
        "#{agreement_key}_acceptance"
      end

      def plural_name
        "#{agreement_key}_acceptances"
      end

      def controller_class_name
        "#{plural_name.camelize}Controller"
      end

      def require_method
        "require_#{agreement_key}"
      end

      def current_user
        options[:current_user]
      end

      def unprocessable_status
        if Rack::Utils::SYMBOL_TO_STATUS_CODE.key?(:unprocessable_content)
          ":unprocessable_content"
        else
          ":unprocessable_entity"
        end
      end
    end
  end
end
