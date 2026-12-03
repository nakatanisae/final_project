# frozen_string_literal: true

# React（別ドメイン）から /api/ 以下へのリクエストだけを許可する
Rails.application.config.middleware.insert_before 0, Rack::Cors do
  allow do
    origins ENV.fetch('FRONTEND_ORIGINS', 'http://localhost:5173').split(',').map(&:strip)

    resource '/api/*',
             headers: :any,
             methods: %i[get post patch delete options]
  end
end
