.PHONY: setup bootstrap build test verify model run samples
setup bootstrap build test verify model:
	@scripts/$@.sh
run: build
	@./todo $(or $(ARGS),list)
samples:
	cd ../rattle/rattle && echo hello | bazel run //tests/programs/cat
	cd ../rattle/rattle && bazel test //tests/runner/stack:stack_test
