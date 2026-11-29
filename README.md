# Linux Week 5 - AI Chat

In this week's assignment, I built a simple AI chat on my cPouta server.

The web application uses Python and flask. Ollama runs the Qwen2.5 0.5B model locally, and mariaDB saves the conversation history. The messages are still available after refreshing the page.

I also configured nginx and systemd to keep the application running. The chat has its own Linux user and runs on a local port.

## CI/CD

I used github actions to automate testing and deployment.

The workflow checks the Python code with Ruff and runs five automated tests using pytest. The tests use mock responses instead of connecting to the real database or AI model.

When a new commit is pushed to the main branch, github Actions runs the tests first. If they pass, the updated application is deployed to server A using tailscale and SSH.

The health endpoint shows the github commit that is currently running on the server.

## Technologies

- Ubuntu 24.04
- Python and Flask
- Ollama and Qwen2.5 0.5B
- MariaDB
- Nginx and Gunicorn
- systemd
- Git and github Actions
- Tailscale and SSH

## Application

http://193.166.24.211/viikko5/


