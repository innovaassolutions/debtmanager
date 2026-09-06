import { createClient } from '@/lib/supabase/server';
import { Badge } from '@/components/ui/badge';
import { Table, TableHeader, TableBody, TableRow, TableHead, TableCell } from '@/components/ui/table';
import { formatCurrency, formatDate } from '@/lib/utils/format';
import { LOAN_STATUS_LABELS } from '@/lib/utils/constants';

export const dynamic = 'force-dynamic';
import Link from 'next/link';
import type { Loan } from '@/types/database';
import { LoansFilter } from '@/components/admin/loans-filter';

interface Props {
  searchParams: Promise<{ status?: string }>;
}

const statusVariant: Record<string, 'success' | 'warning' | 'destructive'> = {
  active: 'success',
  paid_off: 'success',
  defaulted: 'destructive',
};

export default async function LoansPage({ searchParams }: Props) {
  const params = await searchParams;
  const supabase = await createClient();

  let query = supabase
    .from('loans')
    .select('*, creditor:creditors(name)')
    .order('created_at', { ascending: false });

  if (params.status && params.status !== 'all') {
    query = query.eq('status', params.status);
  }

  const { data: loans } = await query;
  const typedLoans = (loans ?? []) as (Loan & { creditor: { name: string } })[];

  const loanIds = typedLoans.map((l) => l.id);

  const [paymentsRes, interestRes, disbursementsRes] = await Promise.all([
    supabase.from('payments').select('loan_id, amount, payment_date').in('loan_id', loanIds),
    supabase.from('interest_accruals').select('loan_id, amount, accrual_date').in('loan_id', loanIds),
    supabase.from('disbursements').select('loan_id, amount, disbursement_date').in('loan_id', loanIds),
  ]);

  const loanRows = typedLoans
    .map((loan) => {
      const payments = (paymentsRes.data ?? []).filter((p) => p.loan_id === loan.id);
      const interest = (interestRes.data ?? []).filter((i) => i.loan_id === loan.id);
      const disbursements = (disbursementsRes.data ?? []).filter((d) => d.loan_id === loan.id);

      const totalPayments = payments.reduce((sum, p) => sum + Number(p.amount), 0);
      const totalInterest = interest.reduce((sum, i) => sum + Number(i.amount), 0);
      const totalDisbursed = disbursements.reduce((sum, d) => sum + Number(d.amount), 0);
      const effectivePrincipal = disbursements.length > 0 ? totalDisbursed : Number(loan.principal);
      const balance = effectivePrincipal + totalInterest - totalPayments;

      const lastActivity = [
        loan.loan_date,
        ...payments.map((p) => p.payment_date),
        ...interest.map((i) => i.accrual_date),
        ...disbursements.map((d) => d.disbursement_date),
      ].reduce((max, d) => (d > max ? d : max));

      return { loan, balance, lastActivity };
    })
    .sort((a, b) => b.lastActivity.localeCompare(a.lastActivity));

  return (
    <div className="space-y-6">
      <div className="flex items-center justify-between">
        <h1 className="text-2xl font-semibold">Loans</h1>
        <Link
          href="/loans/new"
          className="rounded-lg bg-primary px-4 py-2 text-sm font-medium text-primary-foreground transition-colors hover:bg-primary/90"
        >
          New Loan
        </Link>
      </div>

      <LoansFilter currentStatus={params.status ?? 'all'} />

      {typedLoans.length === 0 ? (
        <p className="py-12 text-center text-sm text-muted-foreground">
          No loans found.
        </p>
      ) : (
        <div className="rounded-xl border border-border">
          <Table>
            <TableHeader>
              <TableRow>
                <TableHead>Creditor</TableHead>
                <TableHead>Principal</TableHead>
                <TableHead>Balance</TableHead>
                <TableHead>Rate</TableHead>
                <TableHead>Last Activity</TableHead>
                <TableHead>Status</TableHead>
              </TableRow>
            </TableHeader>
            <TableBody>
              {loanRows.map(({ loan, balance, lastActivity }) => (
                <TableRow key={loan.id}>
                  <TableCell>
                    <Link href={`/loans/${loan.id}`} className="font-medium text-foreground hover:underline">
                      {loan.creditor?.name ?? 'Unknown'}
                    </Link>
                  </TableCell>
                  <TableCell>{formatCurrency(Number(loan.principal))}</TableCell>
                  <TableCell className="font-medium">{formatCurrency(Math.max(0, balance))}</TableCell>
                  <TableCell>{loan.interest_rate}%</TableCell>
                  <TableCell>{formatDate(lastActivity)}</TableCell>
                  <TableCell>
                    <Badge variant={statusVariant[loan.status]}>
                      {LOAN_STATUS_LABELS[loan.status]}
                    </Badge>
                  </TableCell>
                </TableRow>
              ))}
            </TableBody>
          </Table>
        </div>
      )}
    </div>
  );
}
