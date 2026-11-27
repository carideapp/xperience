import { useId, useMemo, useState, type ReactNode } from 'react';
import { Button } from './Button';

export interface ColumnDef<T> {
  key: string;
  header: string;
  sortValue?: (row: T) => string | number;
  render: (row: T) => ReactNode;
}

/**
 * Accessible, responsive, sortable & paginated table built per
 * modern-web-guidance `responsive-table` guidelines.
 */
export function DataTable<T>({
  caption,
  rows,
  columns,
  rowKey,
  pageSize = 15,
}: {
  caption: string;
  rows: T[];
  columns: ColumnDef<T>[];
  rowKey: (row: T) => string;
  pageSize?: number;
}) {
  const captionId = useId();
  const [sortKey, setSortKey] = useState<string | null>(null);
  const [sortAsc, setSortAsc] = useState(true);
  const [page, setPage] = useState(0);

  const sortedRows = useMemo(() => {
    if (!sortKey) return rows;
    const col = columns.find((c) => c.key === sortKey);
    if (!col?.sortValue) return rows;
    const extractor = col.sortValue;
    return [...rows].sort((a, b) => {
      const av = extractor(a);
      const bv = extractor(b);
      if (av < bv) return sortAsc ? -1 : 1;
      if (av > bv) return sortAsc ? 1 : -1;
      return 0;
    });
  }, [rows, columns, sortKey, sortAsc]);

  const totalPages = Math.max(1, Math.ceil(sortedRows.length / pageSize));
  const safePage = Math.min(page, totalPages - 1);
  const visibleRows = sortedRows.slice(safePage * pageSize, (safePage + 1) * pageSize);

  const toggleSort = (col: ColumnDef<T>) => {
    if (!col.sortValue) return;
    if (sortKey === col.key) {
      setSortAsc(!sortAsc);
    } else {
      setSortKey(col.key);
      setSortAsc(true);
    }
    setPage(0);
  };

  return (
    <div className="form-stack">
      <div tabIndex={0} role="region" aria-labelledby={captionId} className="table-wrapper">
        <table className="data-table">
          <caption id={captionId} className="stat-label" style={{ padding: 'var(--space-3) var(--space-4)', textAlign: 'left' }}>
            {caption} ({rows.length})
          </caption>
          <thead>
            <tr>
              {columns.map((col) => {
                const isSorted = sortKey === col.key;
                return (
                  <th
                    key={col.key}
                    scope="col"
                    aria-sort={isSorted ? (sortAsc ? 'ascending' : 'descending') : undefined}
                  >
                    {col.sortValue ? (
                      <button
                        type="button"
                        className="btn-ghost"
                        style={{ padding: 0, font: 'inherit', color: 'inherit', cursor: 'pointer', border: 'none' }}
                        onClick={() => toggleSort(col)}
                      >
                        {col.header} {isSorted ? (sortAsc ? '↑' : '↓') : ''}
                      </button>
                    ) : (
                      col.header
                    )}
                  </th>
                );
              })}
            </tr>
          </thead>
          <tbody>
            {visibleRows.map((row) => (
              <tr key={rowKey(row)}>
                {columns.map((col) => (
                  <td key={col.key} data-label={col.header}>
                    {col.render(row)}
                  </td>
                ))}
              </tr>
            ))}
          </tbody>
        </table>
      </div>

      {totalPages > 1 && (
        <div className="toolbar">
          <span className="stat-label">
            Page {safePage + 1} of {totalPages}
          </span>
          <div className="toolbar-group">
            <Button
              size="sm"
              variant="secondary"
              disabled={safePage === 0}
              onClick={() => setPage((p) => Math.max(0, p - 1))}
            >
              Previous
            </Button>
            <Button
              size="sm"
              variant="secondary"
              disabled={safePage >= totalPages - 1}
              onClick={() => setPage((p) => Math.min(totalPages - 1, p + 1))}
            >
              Next
            </Button>
          </div>
        </div>
      )}
    </div>
  );
}
