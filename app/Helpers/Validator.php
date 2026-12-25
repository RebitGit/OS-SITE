<?php
declare(strict_types=1);

final class Validator
{
    private array $errors = [];

    public function __construct(private readonly array $data) {}

    public function required(string $field, string $message = 'Field is required'): self
    {
        $val = $this->data[$field] ?? '';
        if (is_string($val)) $val = trim($val);
        if ($val === '' || $val === null) $this->errors[$field] = $message;
        return $this;
    }

    public function email(string $field, string $message = 'Invalid email'): self
    {
        if (isset($this->errors[$field])) return $this;
        $val = (string) ($this->data[$field] ?? '');
        if (!filter_var($val, FILTER_VALIDATE_EMAIL)) $this->errors[$field] = $message;
        return $this;
    }

    public function min(string $field, int $min, string $message = ''): self
    {
        if (isset($this->errors[$field])) return $this;
        $val = (string) ($this->data[$field] ?? '');
        if (mb_strlen($val) < $min) $this->errors[$field] = $message ?: "Минимум {$min} символов";
        return $this;
    }

    public function max(string $field, int $max, string $message = ''): self
    {
        if (isset($this->errors[$field])) return $this;
        $val = (string) ($this->data[$field] ?? '');
        if (mb_strlen($val) > $max) $this->errors[$field] = $message ?: "Максимум {$max} символов";
        return $this;
    }

    public function regex(string $field, string $pattern, string $message = 'Invalid format'): self
    {
        if (isset($this->errors[$field])) return $this;
        $val = (string) ($this->data[$field] ?? '');
        if (!preg_match($pattern, $val)) $this->errors[$field] = $message;
        return $this;
    }

    public function in(string $field, array $allowed, string $message = 'Invalid value'): self
    {
        if (isset($this->errors[$field])) return $this;
        $val = $this->data[$field] ?? null;
        if (!in_array($val, $allowed, true)) $this->errors[$field] = $message;
        return $this;
    }

    public function same(string $field, string $otherField, string $message = 'Values do not match'): self
    {
        if (isset($this->errors[$field])) return $this;
        if (($this->data[$field] ?? null) !== ($this->data[$otherField] ?? null)) {
            $this->errors[$field] = $message;
        }
        return $this;
    }

    public function fails(): bool { return !empty($this->errors); }
    public function errors(): array { return $this->errors; }
    public function firstError(): ?string { return $this->errors ? reset($this->errors) : null; }
}
