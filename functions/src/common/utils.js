const nodemailer = require("nodemailer");
async function sendEmail(to, subject, html) {
  const transporter = nodemailer.createTransport({
    service: "gmail",
    auth: {
      user: process.env.GMAIL,
      pass: process.env.GMAIL_PASS,
    },
  });
  const mailOptions = {
    from: process.env.GMAIL,
    to: to,
    subject,
    text: "",
    html,
  };
  await transporter.sendMail(mailOptions);
}
module.exports = {
  sendEmail,
};
