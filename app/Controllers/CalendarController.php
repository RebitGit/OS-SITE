<?php
declare(strict_types=1);

namespace App\Controllers;

use App\Core\Request;
use App\Core\Session;
use App\Core\Database;
use App\Core\Response;

class CalendarController
{
    public function index(Request $request): void
    {
        $userId = (int) Session::get('user_id');
        $month  = (int) ($request->query('month') ?? date('n'));
        $year   = (int) ($request->query('year') ?? date('Y'));
        $selectedDate = (string) ($request->query('date') ?? '');

        if ($month < 1) { $month = 12; $year--; }
        if ($month > 12) { $month = 1; $year++; }

        $first = sprintf('%04d-%02d-01', $year, $month);
        $last  = date('Y-m-t', strtotime($first));

        $rows = Database::query(
            'SELECT * FROM calendar_notes WHERE user_id = ? AND note_date BETWEEN ? AND ? ORDER BY note_date, remind_time, id',
            [$userId, $first, $last]
        )->fetchAll();

        $notesByDate = [];
        foreach ($rows as $r) {
            $notesByDate[$r['note_date']][] = $r;
        }

        $this->render('applications/calendar/index', [
            'month'        => $month,
            'year'         => $year,
            'notesByDate'  => $notesByDate,
            'today'        => date('Y-m-d'),
            'selectedDate' => $selectedDate,
        ]);
    }

    public function add(Request $request): void
    {
        $userId = (int) Session::get('user_id');
        $date   = (string) $request->post('note_date', '');
        $time   = (string) $request->post('remind_time', '');
        $title  = trim((string) $request->post('title', ''));
        $body   = trim((string) $request->post('body', ''));
        $remind = $request->post('remind') ? 1 : 0;

        if ($date !== '' && $title !== '') {
            if ($time === '') $time = null;
            Database::insert(
                'INSERT INTO calendar_notes (user_id, note_date, remind_time, title, body, remind) VALUES (?, ?, ?, ?, ?, ?)',
                [$userId, $date, $time, $title, $body, $remind]
            );
        }

        $ts = strtotime($date);
        Response::redirect('/calendar?month=' . date('n', $ts) . '&year=' . date('Y', $ts) . '&date=' . urlencode($date));
    }

    public function delete(Request $request): void
    {
        $userId = (int) Session::get('user_id');
        $id     = (int) $request->post('id', 0);
        Database::execute('DELETE FROM calendar_notes WHERE id = ? AND user_id = ?', [$id, $userId]);
        Response::redirect('/calendar');
    }

    private function render(string $view, array $data = []): void
    {
        \App\Core\View::render($view, $data, 'app');
    }
}
