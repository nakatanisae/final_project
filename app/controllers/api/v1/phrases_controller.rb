# frozen_string_literal: true

module Api
  module V1
    # フレーズ保存 API。添削結果のおすすめフレーズから選んだもの（1回3つまで）を保存し、復習の予定を作る。
    class PhrasesController < BaseController
      def create
        saved = PhraseSaveService.new(user: current_user, phrase_contents: params[:phrase_contents]).call

        if saved.any?
          render json: { phrases: saved.map { |phrase| phrase.slice(:id, :content) } }, status: :created
        else
          render json: { errors: ['保存するフレーズを選択してください'] }, status: :unprocessable_content
        end
      end
    end
  end
end
