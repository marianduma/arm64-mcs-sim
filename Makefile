SHELL := /usr/bin/env bash

.PHONY: all setup linux rtos hypervisor run clean

all: setup

setup: linux rtos hypervisor

linux:
	./linux/setup.sh

rtos:
	./rtos/setup.sh

hypervisor: rtos
	./hypervisor/setup.sh

run: hypervisor
	./hypervisor/run.sh

clean:
	rm -rf hypervisor/build