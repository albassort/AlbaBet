#!/bin/bash
nim c --cc:clang -d:regTest -d:release --deepcopy:on api
