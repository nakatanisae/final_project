# frozen_string_literal: true

class User < ApplicationRecord
  authenticates_with_sorcery!

  has_many :diaries, dependent: :destroy
  has_many :user_phrases, dependent: :destroy
  has_many :phrases, through: :user_phrases

  validates :name, presence: true
  validates :email, presence: true, uniqueness: true, format: { with: URI::MailTo::EMAIL_REGEXP }
  validates :password, length: { minimum: 6 }, if: -> { new_record? || changes[:crypted_password] }
  validates :password, confirmation: true, if: -> { new_record? || changes[:crypted_password] }
  validates :password_confirmation, presence: true, if: -> { new_record? || changes[:crypted_password] }

  # React（API）用のログイントークン。2週間で期限切れ。
  # パスワードを変更すると、それまでに発行したトークンは使えなくなる。
  generates_token_for :api_access, expires_in: 2.weeks do
    crypted_password
  end
end
