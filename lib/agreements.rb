# frozen_string_literal: true

require "agreements/version"
require "agreements/errors"
require "agreements/identity"
require "agreements/recorder"
require "agreements/enforcement"
require "agreements/engine"

module Agreements
  VERSION_REQUIREMENTS = %i[current any].freeze

  def self.table_name_prefix
    "agreements_"
  end

  class << self
    def current_version(agreement_key)
      Version.current_for(agreement_key)
    end

    def upcoming_version(agreement_key)
      Version.upcoming_for(agreement_key)
    end

    def pending_version(agreement_key, subject:, version: :current)
      unless VERSION_REQUIREMENTS.include?(version)
        raise ArgumentError, "version: must be one of #{VERSION_REQUIREMENTS.map(&:inspect).join(', ')}"
      end

      current = current_version(agreement_key)
      return if current.nil? || current.accepted_by?(subject)
      return if version == :any && accepted_any_version?(agreement_key, subject: subject)

      current
    end

    def accepted_any_version?(agreement_key, subject:)
      Acceptance.joins(:agreement_version).exists?(
        subject_key: identity_key(subject),
        Version.table_name => { agreement_key: agreement_key }
      )
    end

    # Explicit keywords keep this evidence boundary distinct from browser params.
    # rubocop:disable-next Metrics/ParameterLists
    def accept!(agreement_key, version_id:, subject:, actor:, authority:, acceptance_statement:, locale:)
      version = current_version(agreement_key)
      raise VersionNotCurrent, version unless version&.id.to_s == version_id.to_s

      Recorder.call(
        agreement_version: version,
        evidence: {
          subject: subject,
          actor: actor,
          authority: authority,
          acceptance_statement: acceptance_statement,
          locale: locale
        }
      )
    end

    def identity_key(identity)
      Identity.key(identity)
    end
  end

  private_constant :Recorder, :VERSION_REQUIREMENTS
end
