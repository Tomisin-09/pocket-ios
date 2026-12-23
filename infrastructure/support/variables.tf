variable "domain" {
  description = "The server's address. It is built into every copy of the app, so it can't change."
  type        = string
  default     = "api.redmoonpracticestudio.co.uk"
}

variable "support_inbox" {
  description = "Where support messages go, and the only address the server may email."
  type        = string
  default     = "support@decooperations.co.uk"
}

variable "alarm_address" {
  description = "Who hears when a message fails to send."
  type        = string
}
