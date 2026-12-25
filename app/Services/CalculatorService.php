<?php
declare(strict_types=1);
namespace App\Services;

/**
 * Безопасный парсер математических выражений (recursive descent).
 * НИКАКОГО eval().
 */
final class CalculatorService
{
    private string $input;
    private int $pos = 0;

    public static function evaluate(string $expr): float
    {
        $expr = trim($expr);
        if ($expr === '') throw new \InvalidArgumentException('Пустое выражение');
        // Заменяем символы
        $expr = str_replace(['×', '*', '÷', '/', '−'], ['*', '*', '/', '/', '-'], $expr);
        $expr = str_replace(' ', '', $expr);
        $parser = new self($expr);
        $result = $parser->parseExpr();
        if ($parser->pos < strlen($parser->input)) {
            throw new \InvalidArgumentException('Неожиданный символ: ' . $parser->input[$parser->pos]);
        }
        return $result;
    }

    private function __construct(string $input) { $this->input = $input; }

    private function peek(): ?string { return $this->pos < strlen($this->input) ? $this->input[$this->pos] : null; }
    private function consume(): string { return $this->input[$this->pos++]; }

    private function parseExpr(): float
    {
        $left = $this->parseTerm();
        while (in_array($this->peek(), ['+', '-'], true)) {
            $op = $this->consume();
            $right = $this->parseTerm();
            $left = $op === '+' ? $left + $right : $left - $right;
        }
        return $left;
    }

    private function parseTerm(): float
    {
        $left = $this->parsePower();
        while (in_array($this->peek(), ['*', '/', '%'], true)) {
            $op = $this->consume();
            $right = $this->parsePower();
            if ($op === '*') $left *= $right;
            elseif ($op === '/') {
                if (abs($right) < 1e-15) throw new \DivisionByZeroError('Деление на ноль');
                $left /= $right;
            } else {
                $left = $left * ($right / 100);
            }
        }
        return $left;
    }

    private function parsePower(): float
    {
        $base = $this->parseUnary();
        if ($this->peek() === '^') {
            $this->consume();
            $exp = $this->parsePower();
            return pow($base, $exp);
        }
        return $base;
    }

    private function parseUnary(): float
    {
        if ($this->peek() === '-') { $this->consume(); return -$this->parseUnary(); }
        if ($this->peek() === '+') { $this->consume(); return $this->parseUnary(); }
        return $this->parsePrimary();
    }

    private function parsePrimary(): float
    {
        $ch = $this->peek();
        if ($ch === '(') {
            $this->consume();
            $v = $this->parseExpr();
            if ($this->peek() !== ')') throw new \InvalidArgumentException('Ожидалась )');
            $this->consume();
            return $v;
        }
        // sqrt(...)
        if (substr($this->input, $this->pos, 4) === 'sqrt') {
            $this->pos += 4;
            if ($this->peek() !== '(') throw new \InvalidArgumentException('Ожидалась ( после sqrt');
            $this->consume();
            $v = $this->parseExpr();
            if ($this->peek() !== ')') throw new \InvalidArgumentException('Ожидалась ) после sqrt');
            $this->consume();
            if ($v < 0) throw new \InvalidArgumentException('Корень из отрицательного');
            return sqrt($v);
        }
        // Число
        $start = $this->pos;
        while ($this->pos < strlen($this->input) && (ctype_digit($this->input[$this->pos]) || $this->input[$this->pos] === '.')) {
            $this->pos++;
        }
        if ($this->pos === $start) throw new \InvalidArgumentException('Ожидалось число');
        return (float) substr($this->input, $start, $this->pos - $start);
    }
}
