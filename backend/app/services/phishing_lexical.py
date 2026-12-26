"""Lexical and structural URL phishing analyzer (rule-based prototype).

Replaces the original 3-keyword placeholder with structural metrics matching
the proposal (length, Shannon entropy, IP host, '@' trick, subdomains, hyphens,
risky TLDs, HTTP scheme, and credential-harvesting keywords).

Honesty note: This is a transparent heuristic scorer — NOT a trained NLP/TF-IDF
machine learning model (planned for Final Defense).
"""
from collections import Counter
import ipaddress
import math
import re
from urllib.parse import urlparse

RISKY_TLDS = {
    "tk", "ml", "ga", "cf", "gq", "xyz", "top", "zip", "click", "link", "work", "support",
}

SUSPICIOUS_KEYWORDS = {
    "phishing", "malware", "suspicious", "verify", "verification", "login",
    "signin", "password", "credential", "account", "secure", "update",
    "bank", "paypal", "urgent", "suspended", "bonus", "gift", "free", "claim",
}

KNOWN_SAFE_DOMAINS = {
    "vu.edu.bd", "google.com", "github.com", "microsoft.com", "example.com",
}


def shannon_entropy(text: str) -> float:
    if not text:
        return 0.0
    counts = Counter(text)
    length = len(text)
    return -sum((c / length) * math.log2(c / length) for c in counts.values())


def _is_ip_host(host: str) -> bool:
    try:
        ipaddress.ip_address(host)
        return True
    except ValueError:
        return False


def analyze_url(raw_url: str) -> dict:
    """Return dict: scan_result, risk_score (0-100), explanation, signals."""
    url = raw_url.strip()
    if "://" not in url:
        parsed = urlparse("http://" + url)
    else:
        parsed = urlparse(url)

    scheme = parsed.scheme.lower()
    host = (parsed.hostname or "").lower()
    path_and_query = f"{parsed.path or ''}?{parsed.query or ''}".lower()
    full_lower = url.lower()

    score = 0
    signals: list[str] = []

    # 1. Explicit red-flag words from legacy compatibility
    explicit_hits = [w for w in ("phishing", "malware", "suspicious") if w in full_lower]
    if explicit_hits:
        score += 55
        signals.append(f"Contains high-risk keyword(s): {', '.join(explicit_hits)}")

    # 2. Other credential-harvesting keywords
    other_hits = [
        w for w in SUSPICIOUS_KEYWORDS - {"phishing", "malware", "suspicious"}
        if re.search(rf"(^|[^a-z0-9]){re.escape(w)}([^a-z0-9]|$)", full_lower)
    ]
    if other_hits:
        add = min(30, 12 * len(other_hits))
        score += add
        signals.append(f"Sensitive/lure terms found: {', '.join(sorted(other_hits)[:4])}")

    # 3. Raw IP address used instead of domain name
    if host and _is_ip_host(host):
        score += 35
        signals.append(f"Uses raw IP address ({host}) instead of a domain name")

    # 4. '@' symbol can hide the real destination host
    if "@" in url:
        score += 30
        signals.append("Contains '@' symbol (may disguise the real destination)")

    # 5. Unencrypted HTTP
    if scheme == "http":
        score += 12
        signals.append("Uses unencrypted HTTP instead of HTTPS")

    # 6. Long URL
    if len(url) > 100:
        score += 18
        signals.append(f"Unusually long URL ({len(url)} characters)")
    elif len(url) > 75:
        score += 10
        signals.append(f"Long URL ({len(url)} characters)")

    # 7. Excessive subdomains or hyphens in host
    dots = host.count(".")
    if host and not _is_ip_host(host) and dots >= 3:
        score += 15
        signals.append(f"Many subdomains detected ({dots} dots in host)")

    hyphens = host.count("-")
    if hyphens >= 2:
        score += min(18, 6 * hyphens)
        signals.append(f"Multiple hyphens in domain ({hyphens})")

    # 8. Risky TLD
    tld = host.rsplit(".", 1)[-1] if "." in host and not _is_ip_host(host) else ""
    if tld in RISKY_TLDS:
        score += 20
        signals.append(f"Uses frequently abused TLD (.{tld})")

    # 9. High randomness (Shannon entropy) in host
    host_core = host.replace(".", "").replace("-", "")
    entropy = shannon_entropy(host_core)
    if len(host_core) >= 12 and entropy >= 3.6:
        score += 18
        signals.append(f"High domain entropy ({entropy:.2f}) suggests random/generated host")

    # 10. Slight reduction if exact known domain with no severe red flags
    is_exact_known = host in KNOWN_SAFE_DOMAINS
    if is_exact_known and score <= 12 and scheme == "https":
        score = min(score, 5)

    # Ensure benign HTTPS links report low baseline risk
    final_score = max(5, min(99, score))

    if final_score >= 45:
        result = "Suspicious"
        explanation = "Lexical URL check flagged potential phishing signals: " + "; ".join(signals[:4]) + "."
    else:
        result = "Safe"
        if signals:
            explanation = "Low overall risk (" + "; ".join(signals[:2]) + "). No strong phishing pattern found."
        else:
            explanation = "HTTPS domain looks structurally normal with no suspicious lexical signals."

    return {
        "scan_result": result,
        "risk_score": final_score,
        "explanation": explanation,
        "signals": signals,
        "entropy": round(entropy, 2),
    }

