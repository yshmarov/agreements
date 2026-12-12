# frozen_string_literal: true

class FirstAcceptanceController < ApplicationController
  before_action :require_terms

  def index
    render plain: "first acceptance"
  end

  private

  def require_terms
    require_agreement("terms", subject: User.find(params.require(:user_id)), location: "/agreement", version: :any)
  end
end
