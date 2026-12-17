COMPOSE = docker compose -f srcs/docker-compose.yml
LOGIN   = ansimonn
DATA    = /home/$(LOGIN)/data
SECRETS = db_password db_root_password wp_admin_password wp_user_password

all:
	@mkdir -p $(DATA)/wordpress $(DATA)/mariadb
	$(COMPOSE) up -d --build

stop:
	$(COMPOSE) stop

start:
	$(COMPOSE) start

logs:
	$(COMPOSE) logs -f

clean:
	$(COMPOSE) down

fclean:
	$(COMPOSE) down -v --rmi all
	sudo rm -rf $(DATA)/wordpress $(DATA)/mariadb

re: fclean all

.PHONY: all stop start logs clean fclean re
