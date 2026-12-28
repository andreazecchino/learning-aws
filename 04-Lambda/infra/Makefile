TF ?= tofu

.PHONY: init lint plan apply destroy output

init:
	$(TF) init

lint: init
	$(TF) fmt -recursive
	$(TF) validate

plan: init
	$(TF) plan -var="account=000000000000" -var="access_key=test" -var="secret_key=test"

apply: init
	$(TF) apply -auto-approve -var="account=000000000000" -var="access_key=test" -var="secret_key=test"

destroy: init
	$(TF) destroy -auto-approve -var="account=000000000000" -var="access_key=test" -var="secret_key=test"

output:
	$(TF) output
