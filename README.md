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

I also tested what happens when pytest fails. I added a test that was supposed to fail. github Actions stopped the deployment because the test did not pass.

Here is the failed workflow run:

https://github.com/EmppuLyytinen/LinuxWeek5/actions/runs/46289176102

After that I removed the failing test and the deployment worked normally again.

In addition i rebooted server A to check that everything starts automatically. After the reboot nginx, mariadb, Ollama, week5-chat and tailscale were all active. Health endpoint was OK too.

## Server information

I used the Qwen2.5 0.5B model because my server does not have a GPU. Server A has about 3.7 GiB of RAM, so I wanted to use a smaller model.

I also checked the services, file permissions and local ports on Server A.

## Problems and what I learned

The most difficult part was getting GitHub Actions to connect to my server. I had some problems with the Tailscale settings and the deployment script.

After fixing those, the automatic deployment started working.

I learned more about CI/CD, github Actions, SSH, systemd and running a local AI model on Linux.

The chat application uses Server A. Server B works as a read-only replica.

## Server checks

I also checked the server settings and permissions after deploying the application.

- The "week5-chat" service was active and running.
- The application runs as the "week5chat" user and group.
- The application directory is "/opt/week5-chat" and has permissions 750.
- The environment files are owned by root and the "week5chat" group. Both have permissions 640.
- The database user has SELECT, INSERT, UPDATE and DELETE permissions only on "week5_chat".
- Gunicorn listens on "127.0.0.1:5002".
- Ollama listens on "127.0.0.1:11434".

### Model and server resources

I checked the installed Ollama model and server resources.

- Model: "qwen2.5:0.5b-instruct"
- Model size: 397 MB
- RAM: 3.7 GiB total, about 3.1 GiB available during the check
- Disk: 77 GiB total, 71 GiB available
- Disk usage: 8%
- Swap: 0 B

I chose the smaller model because the server runs on CPU without a GPU.

### Commands used for checking

I used these commands to check the services and server settings:

- systemctl status week5-chat
- systemctl show week5-chat -p User -p Group
- sudo ls -ld /opt/week5-chat
- sudo ls -l /etc/week5-chat.env /etc/week5-commit.env
- SHOW GRANTS for the "week5chat" database user
- ollama list
- free -h
- df -h /
- sudo ss -ltnp

The checks showed that service was running and the application and model ports were only listening on localhost.

## Server test results

I checked that everything was working correctly after the deployment.

The week5-chat service was running normally with the user and group "week5chat". I also checked the file permissions. The application folder has permissions 750 and both environment files have permissions 640.

For the database I used a separate user called "week5chat". It only has SELECT, INSERT, UPDATE and DELETE permissions on the "week5_chat" database.

### Ollama and server resources

I tested the AI model by sending it a simple "Hello" message. It answered correctly and I checked the memory usage while the model was running.

The model was using about 486 MB of memory and running completely on CPU. Server A has 3.7 GiB of RAM and about 2.6 GiB was available during the test.

I also checked the disk space. The server has 77 GiB of storage and about 71 GiB was still available. Only 8% of the disk was used.

### Network and security

I checked the ports using the "ss -ltnp" command.

Gunicorn was listening on 127.0.0.1:5002 and Ollama on 127.0.0.1:11434. Neither service was listening on a public interface.

I also checked that the database password was stored in a protected environment file and not in the github repository.

Everything seemed to work like it should during these checks.

## Server command outputs

I also checked the actual server settings to make sure everything was working.

The "systemctl status" command showed that week5-chat was active and running. I also used "systemctl show" to check the user and group. Both were set to "week5chat".

I checked the file permissions using "ls -l". The application folder had permissions 750 and both environment files had permissions 640. The environment files were owned by root and the week5chat group.

I used "SHOW GRANTS" to check the database permissions. The week5chat database user only had SELECT, INSERT, UPDATE and DELETE permissions on the week5_chat database. I left the password information out.

I checked the installed model using "ollama list". Qwen2.5 0.5B was installed and the model file was 397 MB. When I ran the model, "ollama ps" showed 486 MB and 100% CPU usage.

The "free -h" command showed 3.7 GiB of RAM, with about 2.6 GiB available while the model was running. I also checked the disk using "df -h". The server had 77 GiB of storage and 71 GiB was available.

Finally I checked the ports with "ss -ltnp". Gunicorn was listening on 127.0.0.1:5002 and Ollama on 127.0.0.1:11434. Neither was listening on a public interface.

These results matched the server setup I had planned.
## Server command outputs

I checked the services and server settings using these commands. I shortened the outputs a little and left out the password information.

### Service and permissions

    $ systemctl status week5-chat
    Active: active (running)

    $ systemctl show week5-chat -p User -p Group
    User=week5chat
    Group=week5chat

    $ sudo ls -ld /opt/week5-chat
    drwxr-x--- root root /opt/week5-chat

    $ sudo ls -l /etc/week5-chat.env /etc/week5-commit.env
    -rw-r----- root week5chat /etc/week5-chat.env
    -rw-r----- root week5chat /etc/week5-commit.env

### Database permissions

I checked the database user using SHOW GRANTS. I removed the password hash from the output.

    GRANT SELECT, INSERT, UPDATE, DELETE
    ON week5_chat.* TO week5chat@localhost

### Ollama and memory

    $ ollama list
    qwen2.5:0.5b-instruct    397 MB

    $ ollama ps
    qwen2.5:0.5b-instruct    486 MB    100% CPU

    $ free -h
    Mem: 3.7Gi total, 1.1Gi used, 2.6Gi available
    Swap: 0B

    $ df -h /
    Filesystem    Size    Used    Avail    Use%
    /dev/vda1      77G     6.1G     71G      8%

### Local ports

    $ sudo ss -ltnp
    127.0.0.1:5002     gunicorn
    127.0.0.1:11434    ollama

The results showed that the application was running with the correct permissions. Gunicorn and Ollama were also only listening on localhost.
