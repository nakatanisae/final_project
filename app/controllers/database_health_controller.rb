# frozen_string_literal: true

# DBへの接続を確認する。Rails標準の /up はDBに接続しないため、別に用意している。
class DatabaseHealthController < ApplicationController
  skip_before_action :require_login

  def show
    ActiveRecord::Base.with_connection { |connection| connection.select_value('SELECT 1') }
    render_status(:ok)
  rescue ActiveRecord::ActiveRecordError => e
    Rails.logger.error("[DatabaseHealth] #{e.class}")
    render_status(:service_unavailable)
  end

  private

  def render_status(status)
    response.headers['Cache-Control'] = 'no-store'
    head status
  end
end
