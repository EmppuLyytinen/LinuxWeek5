# Linux Week 5 - AI chat

This week's assignment I built a simple AI chat on my cPouta server.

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

## Site link -> http://193.166.24.211/viikko5/

## Database replication

The Week 5 chat uses MariaDB on Server A.

The conversation history is also replicated to Server B using the MariaDB replication configured in Week 4.

I checked the replication on Server B. The database contained 8 saved messages, both replication threads were running and the reported delay was 0 seconds.
## Setup and deployment

I used my existing cPouta Server A for this project.

- The application runs with Flask and Gunicorn on port 5002.
- Ollama runs locally on port 11434.
- Nginx forwards requests from `/viikko5/` to Flask.
- I used a separate Linux user called `week5chat` for the application.
- The application files are stored in `/opt/week5-chat`.
- I configured systemd to start the application automatically.
- The database has its own user with access only to the chat database.

For deployment, I used github Actions. When I push changes to main, the workflow runs Ruff and pytest first. If the tests pass, the updated code is copied to Server A using Tailscale and SSH.

## Security

I also made some changes to keep the application secure.

- Flask and Ollama only listen on localhost.
- The database password is stored in `/etc/week5-chat.env`.
- The environment file is owned by root and the application group, with permissions `640`.
- GitHub Actions uses its own SSH key and deployment user.
- Passwords and private keys are not stored in the repository.

## Testing

I tested the application and deployment during the assignment.

- The AI chat works through the public `/viikko5/` page.
- Messages are saved in mariaDB and can be loaded after refreshing the page.
- A new browser session starts with a separate conversation.
- I tested two successful automatic deployments using different commits.
- I also added a failing pytest test to check the pipeline. The test failed and the deployment was skipped.
- I checked that the database replication to Server B was working.
- The pages from earlier weeks were still working after the deployment.

## Server information

I used the Qwen2.5 0.5B model because my server does not have a GPU. Server A has about 3.7 GiB of RAM, so I wanted to use a smaller model.

I also checked the services, file permissions and local ports on Server A.

## Problems and what I learned

The most difficult part was getting GitHub Actions to connect to my server. I had some problems with the Tailscale settings and the deployment script.

After fixing those, the automatic deployment started working.

I learned more about CI/CD, github Actions, SSH, systemd and running a local AI model on Linux.

The chat application uses Server A. Server B works as a read-only replica.
