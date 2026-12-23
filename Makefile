IMG  ?= $(HOME)/.cache/tmux-jira-views-vm/base.img
VM   ?= tmux-jira-views-test
VIRSH = virsh -c qemu:///system
TF    = terraform -chdir=vm

.PHONY: help install lint test demo secrets fake-jira vm-create vm-destroy vm-start vm-stop vm-dev vm-ip

help:
	@echo "install      installe tmux-jira-views (--link)"
	@echo "test         lance les tests automatises (faux Jira, tmux isole)"
	@echo "demo         enregistre docs/views.gif (vhs + ttyd requis)"
	@echo "lint         shellcheck sur tous les scripts"
	@echo "secrets      cherche des secrets avec gitleaks (fichiers suivis et non ignores)"
	@echo "fake-jira    lance le faux Jira sur localhost:8080"
	@echo "vm-create    cree la VM (terraform apply)"
	@echo "vm-destroy   detruit la VM (terraform destroy)"
	@echo "vm-start     demarre la VM existante"
	@echo "vm-stop      arrete la VM proprement"
	@echo "vm-dev   copie l'arbre local dans la VM (dev) et recharge tmux"
	@echo "vm-ip        affiche l'IP de la VM"

install:
	./install.sh --link

lint:
	shellcheck -x -P SCRIPTDIR scripts/*.sh install.sh tmux-jira-views.tmux tmux/*.sh vm/push.sh tests/run.sh demo/start.sh

demo:
	vhs demo/views.tape

test:
	tests/run.sh

secrets:
	@d=$$(mktemp -d); trap 'rm -rf $$d' EXIT; \
	git ls-files -z --cached --others --exclude-standard | xargs -0 cp --parents -t $$d && \
	gitleaks detect --no-git --source $$d --redact

fake-jira:
	python3 fake-jira/server.py

vm-create:
	$(TF) apply -var image_source=$(IMG)

vm-destroy:
	$(TF) destroy -var image_source=$(IMG)

vm-start:
	$(VIRSH) start $(VM)

vm-stop:
	$(VIRSH) shutdown $(VM)

vm-dev:
	cd vm && ./push.sh --install

vm-ip:
	$(VIRSH) domifaddr $(VM)
