class Order < ApplicationRecord
  belongs_to :user
  has_many :order_items, dependent: :destroy
  has_one :delivery, dependent: :destroy
  has_one :payment, as: :payable, dependent: :destroy

  validates :status, presence: true
  validates :total_amount, numericality: { greater_than_or_equal_to: 0 }

  enum :status, {
    pending: "pending",
    paid: "paid",
    shipped: "shipped",
    delivered: "delivered",
    cancelled: "cancelled"
  }, default: :pending

  # `prefix: :payment` evita colidir com os predicados de `status` (que já
  # tem `paid?`) mantendo os valores da coluna limpos — sem o prefixo, as
  # chaves tinham de ser renomeadas (`payment_paid`, `payment_refunded`) para
  # não colidir, mas isso faz o leitor `payment_status` devolver a chave
  # ("payment_paid") em vez do valor guardado ("paid"), partindo qualquer
  # cliente (como a app mobile) que espere o valor limpo no JSON.
  enum :payment_status, {
    unpaid: "unpaid",
    paid: "paid",
    failed: "failed",
    refunded: "refunded"
  }, default: :unpaid, prefix: :payment

  before_validation :set_defaults

  # Interface comum a qualquer "payable" (ver Payment#payable), para os
  # serviços de pagamento não precisarem de saber se estão a lidar com uma
  # Order ou um ServiceRequest. Métodos normais, não `alias_method` — os
  # atributos do ActiveRecord (`total_amount`, `user_id`) só existem como
  # métodos reais depois de gerados em runtime; `alias_method` procura-os
  # no carregamento da classe e falha.
  def payment_amount
    total_amount
  end

  def billing_user_id
    user_id
  end

  def billing_user
    user
  end

  def mark_paid!
    update!(payment_status: "paid", status: (pending? ? "paid" : status))
  end

  def mark_refunded!
    update!(payment_status: "refunded")
  end

  private

  def set_defaults
    self.status ||= "pending"
    self.payment_status ||= "unpaid"
    self.total_amount ||= 0
    self.delivery_fee ||= 0
  end
end
