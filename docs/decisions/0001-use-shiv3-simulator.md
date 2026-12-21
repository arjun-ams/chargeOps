# 0001: Use shiv3/ocpp-cp-simulator

## Problem
We need a charger simulator that speaks OCPP 1.6J with HTTP Basic auth.

## Choice
shiv3/ocpp-cp-simulator (Apache-2.0), run from its Docker image in JSON mode, pinned by digest.

## Why
Driven from a script through stdin, sends fault codes, needs no open ports.

## What we rejected
SAP's simulator (Docker setup less documented) and writing our own (it would only test our
own reading of OCPP).

## What it costs
A small third-party project. Its image is built from its main branch, so updates need a new digest.
