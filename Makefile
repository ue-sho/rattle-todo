.PHONY: setup bootstrap build test verify model run samples demo
setup bootstrap build test verify model samples demo:
	@scripts/$@.sh
run: build
	@./todo $(or $(ARGS),list)
