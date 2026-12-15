"""Shared request prompt builder for xman's decision-set generation.

The SAME template must be produced by build_decision_set.py and
interface/agents/decisions.zig `gruPrompt`. Keep them in sync; the output is
converted into the structured request consumed by the current Qwen/GLiDE head.

Zig gruPrompt:
    GRU_PRE "Request:\\n" state "\\n\\nQuestion: " instructions "\\n\\nOptions:\\n"
    "{i+1}. {key[:=desc]}\\n" ... GRU_TAIL
where the pair is `key` if desc == key else `key: desc`.
"""

PRE = (
    "You are choosing the option that best matches the request. Options are numbered; "
    "reply with the number of the best option.\n\n"
)
TAIL = "\nBest option number:"


def _pair(key, desc):
    k = (key or "").strip()
    d = (desc or "").strip()
    return k if d == k else f"{k}: {d}"


def build_prompt(state, instructions, options):
    """options: iterable of (key, desc); returns the exact runtime prompt string."""
    parts = [PRE, "Request:\n", state, "\n\nQuestion: ", instructions, "\n\nOptions:\n"]
    for i, (key, desc) in enumerate(options, start=1):
        parts.append(f"{i}. {_pair(key, desc)}\n")
    parts.append(TAIL)
    return "".join(parts)
