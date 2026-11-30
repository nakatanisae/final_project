# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Health check', type: :request do
  describe 'GET /up' do
    it 'returns success without authentication' do
      get rails_health_check_path

      expect(response).to have_http_status(:success)
    end
  end

  describe 'GET /up/db' do
    it 'returns success without authentication' do
      get database_health_check_path

      expect(response).to have_http_status(:ok)
    end

    it 'is not cached' do
      get database_health_check_path

      expect(response.headers['Cache-Control']).to eq('no-store')
    end

    it 'returns service unavailable without details when the database is down' do
      allow(ActiveRecord::Base).to receive(:with_connection)
        .and_raise(ActiveRecord::ConnectionNotEstablished, 'secret-host')

      get database_health_check_path

      expect(response).to have_http_status(:service_unavailable)
      expect(response.body).to be_empty
    end
  end
end
