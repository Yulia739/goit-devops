from django.db import connection
from django.http import HttpResponse
from django.shortcuts import render


def home(request):
    with connection.cursor() as cursor:
        cursor.execute("SELECT version();")
        db_version = cursor.fetchone()[0]
    return render(request, "core/index.html", {"db_version": db_version})


def healthz(request):
    # Deliberately does NOT touch the database - used as the liveness/startup
    # probe target (charts/django-app) so a slow/unavailable DB doesn't cause
    # Kubernetes to restart otherwise-healthy pods. Readiness still uses "/"
    # (home), which does check DB connectivity before receiving traffic.
    return HttpResponse("ok")
