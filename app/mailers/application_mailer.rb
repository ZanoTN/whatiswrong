class ApplicationMailer < ActionMailer::Base
  helper ApplicationHelper
  default from: "from@example.com"
  layout "mailer"
end
