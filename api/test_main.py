"""Runs against the Firestore emulator; see .github/workflows/ci.yml."""
import os
from concurrent.futures import ThreadPoolExecutor

import pytest
from flask import Flask, request

import main

assert os.environ.get("FIRESTORE_EMULATOR_HOST"), "Start the emulator first, so real data is never touched"
app = Flask(__name__)


def call(method):
    with app.test_request_context("/api/visits", method=method):
        return main.visits(request)


@pytest.fixture(autouse=True)
def empty():
    main._visits().delete()


def test_starts_at_zero():
    assert call("GET")[0] == {"count": 0}


def test_reading_does_not_count():
    call("POST")
    call("GET")
    assert call("GET")[0] == {"count": 1}


def test_no_visit_is_lost_when_many_arrive_together():
    with ThreadPoolExecutor(20) as pool:
        list(pool.map(lambda _: call("POST"), range(60)))
    assert call("GET")[0] == {"count": 60}


def test_other_methods_are_refused():
    assert call("DELETE")[1] == 405
    assert call("GET")[0] == {"count": 0}
