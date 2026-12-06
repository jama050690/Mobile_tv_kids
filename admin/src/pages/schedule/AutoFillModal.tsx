import { useState, type FormEvent } from 'react';
import { errorText } from '../../api/client';
import { scheduleApi } from '../../api/endpoints';
import type { AutoFillResult } from '../../api/types';
import { Field, Modal } from '../../components/ui';
import { addDays } from '../../lib/time';

/**
 * Jadvalni avtomatik to'ldirish: bir tugma bilan bir haftalik efir.
 * Server kanal yoshiga mos, faol va URL'i ishlaydigan dasturlarni olib,
 * har kunning efir oynasidagi bo'sh joylarini orqama-orqa to'ldiradi.
 */
export function AutoFillModal({
  channelId,
  tz,
  startDate,
  onClose,
  onDone,
}: {
  channelId: string;
  tz: string;
  startDate: string;
  onClose(): void;
  onDone(r: AutoFillResult): void;
}) {
  const [from, setFrom] = useState(startDate);
  const [days, setDays] = useState('7');
  // Standart oyna ilovadagi tungi rejimga mos: 07:00–21:00
  const [dayStart, setDayStart] = useState('07:00');
  const [dayEnd, setDayEnd] = useState('21:00');
  const [gapSec, setGapSec] = useState('0');
  const [shuffle, setShuffle] = useState(true);
  const [replace, setReplace] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [busy, setBusy] = useState(false);

  const n = Math.max(1, Math.min(31, Number(days) || 1));

  const submit = async (e: FormEvent) => {
    e.preventDefault();
    if (dayEnd <= dayStart) return setError('Tugash vaqti boshlanishdan keyin bo‘lishi kerak');
    setBusy(true);
    setError(null);
    try {
      onDone(
        await scheduleApi.autoFill({
          channelId,
          startDate: from,
          days: n,
          timezone: tz,
          dayStart,
          dayEnd,
          shuffle,
          replace,
          gapSec: Math.max(0, Math.min(3600, Number(gapSec) || 0)),
        }),
      );
    } catch (err) {
      setError(errorText(err));
    } finally {
      setBusy(false);
    }
  };

  return (
    <Modal
      title="Jadvalni avto-to‘ldirish"
      onClose={onClose}
      footer={
        <>
          <button type="button" className="btn" onClick={onClose}>
            Bekor qilish
          </button>
          <button className={`btn ${replace ? 'btn-danger' : 'btn-primary'}`} form="auto-form" disabled={busy}>
            {busy ? 'To‘ldirilmoqda...' : `${n} kunni to‘ldirish`}
          </button>
        </>
      }
    >
      <form id="auto-form" className="stack" onSubmit={submit}>
        {error && <div className="alert alert-error pre">{error}</div>}
        <p className="small muted">
          Kanal yoshiga mos, faol va URL’i ishlaydigan barcha dasturlar navbat bilan qo‘yiladi. O‘tib ketgan vaqt
          to‘ldirilmaydi. Vaqt zonasi: <b>{tz}</b>
        </p>

        <div className="row gap-sm">
          <Field label="Boshlanish sanasi">
            <input type="date" value={from} onChange={(e) => setFrom(e.target.value)} required />
          </Field>
          <Field label="Necha kun" hint={`${from} — ${addDays(from, n - 1)}`}>
            <input type="number" min={1} max={31} value={days} onChange={(e) => setDays(e.target.value)} />
          </Field>
        </div>

        <div className="row gap-sm">
          <Field label="Efir boshlanishi">
            <input type="time" value={dayStart} onChange={(e) => setDayStart(e.target.value)} required />
          </Field>
          <Field label="Efir tugashi">
            <input type="time" value={dayEnd} onChange={(e) => setDayEnd(e.target.value)} required />
          </Field>
          <Field label="Oraliq (soniya)">
            <input type="number" min={0} max={3600} value={gapSec} onChange={(e) => setGapSec(e.target.value)} />
          </Field>
        </div>

        <label className="row gap-sm">
          <input type="checkbox" checked={shuffle} onChange={(e) => setShuffle(e.target.checked)} />
          <span>Dasturlar tartibini aralashtirish</span>
        </label>
        <label className="row gap-sm">
          <input type="checkbox" checked={replace} onChange={(e) => setReplace(e.target.checked)} />
          <span>
            Efir oynasidagi mavjud jadvalni <b>o‘chirib</b>, qaytadan to‘ldirish
          </span>
        </label>
        {!replace && <p className="small muted">O‘chirilmasa: mavjud slotlar saqlanadi, faqat bo‘sh joylar to‘ldiriladi.</p>}
      </form>
    </Modal>
  );
}
