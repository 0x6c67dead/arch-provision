.PHONY: bootstrap provision aur check snapshot

bootstrap:
	./scripts/00-bootstrap.sh

provision:
	cd ansible && ansible-playbook site.yml --ask-become-pass

aur:
	./scripts/install-aur.sh

check:
	cd ansible && ansible-playbook site.yml --syntax-check

snapshot:
	./scripts/snapshot.sh
