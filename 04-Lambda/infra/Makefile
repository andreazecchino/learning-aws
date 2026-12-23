TF ?= tofu

.PHONY: init lint plan apply destroy output

init:
	$(TF) init

lint: init
	$(TF) fmt -check -recursive
	$(TF) validate

plan: init
	$(TF) plan -var="account=000000000000"

apply: init
	$(TF) apply -auto-approve -var="account=000000000000"

destroy: init
	$(TF) destroy -auto-approve -var="account=000000000000"

output:
	$(TF) output
