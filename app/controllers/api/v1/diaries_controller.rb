# frozen_string_literal: true

module Api
  module V1
    # 日記の投稿 API。保存したあとに AI 添削を行い、結果をまとめて返す。
    class DiariesController < BaseController
      def create
        diary = current_user.diaries.build(diary_params)

        if diary.save
          corrected = GeminiCorrectionService.new(diary).call
          render json: { diary: diary_json(diary), correction_failed: !corrected }, status: :created
        else
          render json: { errors: diary.errors.full_messages }, status: :unprocessable_content
        end
      end

      private

      def diary_params
        params.expect(diary: [:content])
      end

      def diary_json(diary)
        diary.slice(:id, :content, :corrected_text, :feedback, :suggested_phrases, :created_at)
      end
    end
  end
end
