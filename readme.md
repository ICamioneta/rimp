

# RIMP

IMP as shown in my Programming Languages: Principles and Design classes, but it is reversible and has stacks. Reversible IMP!

## Running

```bash
cargo run -- examples/addone.rimp 5
```

runs the addone rimp file, which adds one to the first argument.

`cargo debug -- filename [args]` will also output the entire store state, so you can check what values are left over.

## Language

RIMP is split into commands, arythmetic expressions, boolean expressions, and RValues (right values). 

Mutable memory comes in two stores:

- The location store is a finite set of locations (**LOC**) that store integers. Locations can use any alphanumeric label and don't need declaration. All locations initially store the number 0.

- The stack store is a finite set of locations (**StackLoc**) that store lists of integers. Like **Loc**, they can have any alphanumeric label. All stacks are initially empty.

The only way to interact with stacks is the stack operations: `push` and `pop`. These always have the stack label on their right side, so there is never ambiguity between **Loc** and **StackLoc**. A **Loc** and a **StackLoc** may share a label.

### Syntax

Here are the syntax of RIMP, in BNF form:

```bnf
AExp: a ::= n | X | a + a | a - a | a * a | a ^ a
BExp: b ::= true | false | a = a | a <= a | not b | b and b | b or b
RVal: r ::= a | b
Com: c ::= skip | Y += r | Y ^= r |c; c | if b then c else c fi b
            | from b do c loop c until b | X push S | X pop S
```

where `n` is any integer, X and Y are strictly different locations (extending to arythmetic and boolean expressions), and S is a stack. The literals `true` and `false` are the Booleans. In a `RVal`, `false` is evaluated as 0 and `true` is evaluated as 1. 

The behaviour of `if`, `loop` and stack operations require some clarification:

- `if b then c else c' fi b'`: `b` and `b'` must match in truth before and after execution. If they are true, `c` is exexuted. Else, `c'` is executed. The co-truth of `b` and `b'` are not checked by the compiler; if they mismatch the interpreter will flag an error.
- `from b do c loop c' until b'`: `b` must be true initially, then after one step of execution it must be false for the duration of the loop. `c` is executed, `b'` is checked. If false, `c'` is executed, `c` is executed (permitting that `b` is false), and `b'` is checked again. If, when checked, `b'` is true, the loop exits. The correctness of the booleans is also programmer responsibility, but the interpreter will flag an error if `b` is true during the loop sequence.
- `X push S`: A new integer is created at the head of S, of value 0. This value is then swapped with X, so X is zeroed.
- `X pop S`: X must be 0 and S must contain at least one value. If these conditions are not met, the interpreter produces an error since the semantics get stuck. The values of X and the head of X are swapped, and the head of S is removed.

### Shorthand

In addition to the fundamental expression, there are also useful shorthands:

```
X <=> Y := X ^= Y; Y ^= X; X ^= Y
X -= b := if b then X += -1 else skip fi b
X -= a := X += 0 - a
X -= n := X += 0 - n
X -= Y := X += 0 - Y
X where b is expected := X = 1

-a := 0 - a

a != a' := not (a = a')
a <  a' := a + 1 <= a'
a >= a' = a' <= a
a >  a' := a' < a
b xor b' := (b or b') and not (b and b')

if b then c fi b' := if b then c else skip fi b'
from b do c until b' := from b do c loop skip until b'
from b loop c until b' := from b do skip loop c until b' (while-like)
```

### Inversions

The inversions of each command is recognised by the inverse function `I(c)`:

```
I(c; c') := I(c'); I(c)
I(skip) := skip
I(Y += r) := Y -= r 
I(Y ^= r) := Y ^= r
I(if b then c else c' fi b') := if b' then I(c) else I(c') fi b
I(from b do c loop c' until b') := from b' do I(c) loop I(c') until b
I(X push S) := X pop S
I(X pop S) := X push S
```

The inverse of `+=` references the shorthand of `-=`

### I/O

The interpreter takes the program as an argument, and then any number of parsable integers. The input arguments are then pushed in reverse order into the `in` stack, so the first argument is the head.

At the end of execution, the interpreter outputs the values in the `out` stack, printing the head last.

The reverse interpreter takes values to put in the `out` stack in the same order they're printed. Then, simply by running the inverse function, calculates the corresponding `in` stack.

A well formed program ends execution with all location values set to 0 and all stacks empty apart from the `out` stack. The interpreter warns at the end of execution if this is not the case.

### Precedence

Expressions are evaluated from left to right. Operation precedence:

^ -> \* -> - -> +
