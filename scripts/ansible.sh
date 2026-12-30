#!/bin/bash
apt update -y
apt install -y ansible
ansible --version > /tmp/ansible-version.txt