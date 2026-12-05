"""Small sample module — something to `swatcat` on the QNX guest.

It is deliberately plain: comments, docstrings, a couple of functions and a
class, so the file has some shape to look at in the viewer.
"""

from dataclasses import dataclass


@dataclass
class Planet:
    name: str
    diameter_km: int
    moons: int

    @property
    def radius_km(self) -> int:
        return self.diameter_km // 2


PLANETS = [
    Planet("Mercury", 4879, 0),
    Planet("Venus", 12104, 0),
    Planet("Earth", 12756, 1),
    Planet("Mars", 6792, 2),
    Planet("Jupiter", 142984, 79),
]


def biggest(planets):
    """Return the planet with the largest diameter."""
    return max(planets, key=lambda p: p.diameter_km)


def total_moons(planets):
    return sum(p.moons for p in planets)


def main():
    for p in PLANETS:
        print(f"{p.name:<8} r={p.radius_km:>6,} km  moons={p.moons}")
    print(f"biggest: {biggest(PLANETS).name}")
    print(f"moons in sample: {total_moons(PLANETS)}")


if __name__ == "__main__":
    main()
