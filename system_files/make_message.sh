cd /root
pandoc html_message.md -o message.html
mv message.html /var/www/html/message.html
rm html_message.md