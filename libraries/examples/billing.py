"""billing.py — a longer sample module for swatcat's pager.

Exercises most of what the viewer colours: docstrings, comments, decorators,
f-strings, numbers, keywords, a handful of classes and functions, and enough
lines that the pager actually needs paging.
"""

from __future__ import annotations

import json
import math
from dataclasses import dataclass, field
from datetime import date, timedelta
from enum import Enum
from typing import Iterable, Iterator

# --- domain -----------------------------------------------------------------


class Plan(Enum):
    FREE = "free"
    PRO = "pro"
    TEAM = "team"
    ENTERPRISE = "enterprise"


PLAN_PRICES = {
    Plan.FREE: 0.00,
    Plan.PRO: 12.00,
    Plan.TEAM: 49.00,
    Plan.ENTERPRISE: 199.00,
}

TAX_RATES = {
    "US": 0.07,
    "DE": 0.19,
    "GB": 0.20,
    "IN": 0.18,
    "AU": 0.10,
}


@dataclass(frozen=True)
class Address:
    line1: str
    city: str
    postal_code: str
    country: str

    def formatted(self) -> str:
        return f"{self.line1}, {self.city} {self.postal_code}, {self.country}"


@dataclass
class Customer:
    name: str
    email: str
    plan: Plan = Plan.FREE
    country: str = "US"
    address: Address | None = None
    tags: list[str] = field(default_factory=list)

    @property
    def is_paying(self) -> bool:
        return self.plan is not Plan.FREE

    def monthly_price(self) -> float:
        return PLAN_PRICES[self.plan]

    def tax_rate(self) -> float:
        return TAX_RATES.get(self.country, 0.0)


@dataclass
class LineItem:
    description: str
    quantity: int
    unit_price: float

    def subtotal(self) -> float:
        return round(self.quantity * self.unit_price, 2)


@dataclass
class Invoice:
    customer: Customer
    issued: date
    items: list[LineItem] = field(default_factory=list)
    paid: bool = False

    @property
    def due(self) -> date:
        return self.issued + timedelta(days=30)

    def net_total(self) -> float:
        return round(sum(item.subtotal() for item in self.items), 2)

    def tax_total(self) -> float:
        return round(self.net_total() * self.customer.tax_rate(), 2)

    def gross_total(self) -> float:
        return round(self.net_total() + self.tax_total(), 2)

    def overdue(self, today: date | None = None) -> bool:
        today = today or date.today()
        return not self.paid and today > self.due

    def to_dict(self) -> dict:
        return {
            "customer": self.customer.email,
            "issued": self.issued.isoformat(),
            "due": self.due.isoformat(),
            "net": self.net_total(),
            "tax": self.tax_total(),
            "gross": self.gross_total(),
            "paid": self.paid,
            "items": [
                {
                    "description": item.description,
                    "quantity": item.quantity,
                    "unit_price": item.unit_price,
                }
                for item in self.items
            ],
        }


# --- service ----------------------------------------------------------------


class Billing:
    def __init__(self, customers: Iterable[Customer]) -> None:
        self._customers = {c.email: c for c in customers}
        self._invoices: list[Invoice] = []

    def add_customer(self, customer: Customer) -> None:
        if customer.email in self._customers:
            raise ValueError(f"duplicate customer: {customer.email}")
        self._customers[customer.email] = customer

    def find(self, email: str) -> Customer:
        try:
            return self._customers[email]
        except KeyError as exc:
            raise LookupError(f"unknown customer {email}") from exc

    def bill(self, email: str, items: Iterable[LineItem]) -> Invoice:
        customer = self.find(email)
        invoice = Invoice(customer=customer, issued=date.today(), items=list(items))
        self._invoices.append(invoice)
        return invoice

    def outstanding(self) -> list[Invoice]:
        return [inv for inv in self._invoices if not inv.paid]

    def overdue(self, today: date | None = None) -> Iterator[Invoice]:
        for invoice in self._invoices:
            if invoice.overdue(today):
                yield invoice

    def revenue(self, plan: Plan | None = None) -> float:
        total = 0.0
        for invoice in self._invoices:
            if invoice.paid and (plan is None or invoice.customer.plan is plan):
                total += invoice.gross_total()
        return round(total, 2)

    def summary(self) -> dict:
        by_plan: dict[str, dict[str, float]] = {}
        for customer in self._customers.values():
            bucket = by_plan.setdefault(customer.plan.value, {"customers": 0, "mrr": 0.0})
            bucket["customers"] += 1
            bucket["mrr"] += customer.monthly_price()
        return {
            "customers": len(self._customers),
            "invoices": len(self._invoices),
            "outstanding": len(self.outstanding()),
            "by_plan": by_plan,
        }


# --- helpers ----------------------------------------------------------------


def money(value: float, currency: str = "USD") -> str:
    symbols = {"USD": "$", "EUR": "€", "GBP": "£", "INR": "₹"}
    return f"{symbols.get(currency, currency)} {value:,.2f}"


def compound(principal: float, rate: float, periods: int) -> float:
    """Compound `principal` at `rate` for `periods`, rounded to cents."""
    return round(principal * math.pow(1.0 + rate, periods), 2)


def clamp(value: float, low: float, high: float) -> float:
    return max(low, min(high, value))


def paged(items: list, size: int) -> Iterator[list]:
    for start in range(0, len(items), size):
        yield items[start : start + size]


def load_customers(path: str) -> list[Customer]:
    with open(path, "r", encoding="utf-8") as handle:
        raw = json.load(handle)
    out: list[Customer] = []
    for row in raw:
        address = row.get("address")
        out.append(
            Customer(
                name=row["name"],
                email=row["email"],
                plan=Plan(row.get("plan", "free")),
                country=row.get("country", "US"),
                address=Address(**address) if address else None,
                tags=list(row.get("tags", [])),
            )
        )
    return out


def main() -> int:
    billing = Billing(
        [
            Customer("Ada Lovelace", "ada@example.com", Plan.PRO, "GB"),
            Customer("Grace Hopper", "grace@example.com", Plan.TEAM, "US"),
            Customer("Alan Turing", "alan@example.com", Plan.FREE, "GB", tags=["beta"]),
        ]
    )
    invoice = billing.bill(
        "ada@example.com",
        [
            LineItem("Pro plan", 1, 12.00),
            LineItem("Extra seat", 2, 6.00),
            LineItem("Support", 1, 25.00),
        ],
    )
    print(invoice.to_dict())
    print("net", money(invoice.net_total()))
    print("tax", money(invoice.tax_total()))
    print("gross", money(invoice.gross_total()))
    print("summary", json.dumps(billing.summary(), indent=2, sort_keys=True))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
