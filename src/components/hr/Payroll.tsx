import { useState } from 'react';
import { DollarSign, Download, Send, CheckCircle, Clock, AlertCircle, TrendingUp } from 'lucide-react';
import { BarChart, Bar, XAxis, YAxis, CartesianGrid, Tooltip, ResponsiveContainer } from 'recharts';

interface PayrollEntry {
  id: string;
  employee: string;
  avatar: string;
  department: string;
  baseSalary: number;
  bonus: number;
  deductions: number;
  netSalary: number;
  status: 'paid' | 'pending' | 'processing';
  payDate: string;
}

const payrollData: PayrollEntry[] = [
  {
    id: '1',
    employee: 'María González',
    avatar: 'MG',
    department: 'Tecnología',
    baseSalary: 4500,
    bonus: 500,
    deductions: 950,
    netSalary: 4050,
    status: 'paid',
    payDate: '2024-11-30',
  },
  {
    id: '2',
    employee: 'Carlos Ruiz',
    avatar: 'CR',
    department: 'Producto',
    baseSalary: 5200,
    bonus: 800,
    deductions: 1200,
    netSalary: 4800,
    status: 'paid',
    payDate: '2024-11-30',
  },
  {
    id: '3',
    employee: 'Ana Martínez',
    avatar: 'AM',
    department: 'RRHH',
    baseSalary: 4000,
    bonus: 300,
    deductions: 860,
    netSalary: 3440,
    status: 'pending',
    payDate: '2024-12-30',
  },
  {
    id: '4',
    employee: 'Pedro Silva',
    avatar: 'PS',
    department: 'Ventas',
    baseSalary: 3800,
    bonus: 1200,
    deductions: 1000,
    netSalary: 4000,
    status: 'processing',
    payDate: '2024-12-30',
  },
];

const monthlyTrend = [
  { month: 'Jul', total: 442000 },
  { month: 'Ago', total: 445000 },
  { month: 'Sep', total: 448000 },
  { month: 'Oct', total: 452000 },
  { month: 'Nov', total: 458000 },
  { month: 'Dic', total: 458000 },
];

export function Payroll() {
  const [selectedMonth, setSelectedMonth] = useState('2024-11');

  const stats = {
    total: payrollData.reduce((sum, p) => sum + p.netSalary, 0),
    paid: payrollData.filter(p => p.status === 'paid').length,
    pending: payrollData.filter(p => p.status === 'pending').length,
    avgSalary: Math.round(payrollData.reduce((sum, p) => sum + p.netSalary, 0) / payrollData.length),
  };

  const getStatusColor = (status: string) => {
    switch (status) {
      case 'paid':
        return 'bg-green-100 dark:bg-green-900/30 text-green-700 dark:text-green-400';
      case 'pending':
        return 'bg-orange-100 dark:bg-orange-900/30 text-orange-700 dark:text-orange-400';
      case 'processing':
        return 'bg-blue-100 dark:bg-blue-900/30 text-blue-700 dark:text-blue-400';
      default:
        return 'bg-gray-100 dark:bg-gray-900/30 text-gray-700 dark:text-gray-400';
    }
  };

  const getStatusLabel = (status: string) => {
    switch (status) {
      case 'paid':
        return 'Pagada';
      case 'pending':
        return 'Pendiente';
      case 'processing':
        return 'Procesando';
      default:
        return status;
    }
  };

  const getStatusIcon = (status: string) => {
    switch (status) {
      case 'paid':
        return <CheckCircle className="w-5 h-5 text-green-500" />;
      case 'pending':
        return <AlertCircle className="w-5 h-5 text-orange-500" />;
      case 'processing':
        return <Clock className="w-5 h-5 text-blue-500" />;
      default:
        return null;
    }
  };

  return (
    <div className="space-y-6">
      {/* Header */}
      <div className="flex items-center justify-between">
        <div>
          <h2 className="text-gray-900 dark:text-white text-2xl">Nóminas</h2>
          <p className="text-gray-500 dark:text-gray-400 text-sm mt-1">
            Gestión de pagos y salarios
          </p>
        </div>
        
        <div className="flex gap-2">
          <button className="flex items-center gap-2 bg-green-600 hover:bg-green-700 text-white px-4 py-2 rounded-lg transition-colors">
            <Send className="w-5 h-5" />
            Procesar Nóminas
          </button>
          <button className="flex items-center gap-2 bg-indigo-600 hover:bg-indigo-700 text-white px-4 py-2 rounded-lg transition-colors">
            <Download className="w-5 h-5" />
            Exportar
          </button>
        </div>
      </div>

      {/* Stats Cards */}
      <div className="grid grid-cols-1 md:grid-cols-4 gap-6">
        <div className="bg-white dark:bg-slate-800 rounded-xl p-6 border border-gray-200 dark:border-slate-700">
          <div className="flex items-start justify-between">
            <div>
              <p className="text-gray-500 dark:text-gray-400 text-sm">Total Nómina</p>
              <p className="text-3xl text-indigo-600 dark:text-indigo-400 mt-2">
                ${stats.total.toLocaleString()}
              </p>
              <p className="text-xs text-gray-500 dark:text-gray-400 mt-1">Este mes</p>
            </div>
            <div className="bg-indigo-100 dark:bg-indigo-900/40 p-3 rounded-lg">
              <DollarSign className="w-6 h-6 text-indigo-600 dark:text-indigo-400" />
            </div>
          </div>
        </div>

        <div className="bg-white dark:bg-slate-800 rounded-xl p-6 border border-gray-200 dark:border-slate-700">
          <div className="flex items-start justify-between">
            <div>
              <p className="text-gray-500 dark:text-gray-400 text-sm">Pagadas</p>
              <p className="text-3xl text-green-600 dark:text-green-400 mt-2">{stats.paid}</p>
              <p className="text-xs text-gray-500 dark:text-gray-400 mt-1">Completadas</p>
            </div>
            <div className="bg-green-100 dark:bg-green-900/40 p-3 rounded-lg">
              <CheckCircle className="w-6 h-6 text-green-600 dark:text-green-400" />
            </div>
          </div>
        </div>

        <div className="bg-white dark:bg-slate-800 rounded-xl p-6 border border-gray-200 dark:border-slate-700">
          <div className="flex items-start justify-between">
            <div>
              <p className="text-gray-500 dark:text-gray-400 text-sm">Pendientes</p>
              <p className="text-3xl text-orange-600 dark:text-orange-400 mt-2">{stats.pending}</p>
              <p className="text-xs text-gray-500 dark:text-gray-400 mt-1">Por procesar</p>
            </div>
            <div className="bg-orange-100 dark:bg-orange-900/40 p-3 rounded-lg">
              <Clock className="w-6 h-6 text-orange-600 dark:text-orange-400" />
            </div>
          </div>
        </div>

        <div className="bg-white dark:bg-slate-800 rounded-xl p-6 border border-gray-200 dark:border-slate-700">
          <div className="flex items-start justify-between">
            <div>
              <p className="text-gray-500 dark:text-gray-400 text-sm">Salario Promedio</p>
              <p className="text-3xl text-blue-600 dark:text-blue-400 mt-2">
                ${stats.avgSalary.toLocaleString()}
              </p>
              <p className="text-xs text-gray-500 dark:text-gray-400 mt-1">Por empleado</p>
            </div>
            <div className="bg-blue-100 dark:bg-blue-900/40 p-3 rounded-lg">
              <TrendingUp className="w-6 h-6 text-blue-600 dark:text-blue-400" />
            </div>
          </div>
        </div>
      </div>

      {/* Trend Chart */}
      <div className="bg-white dark:bg-slate-800 rounded-xl p-6 border border-gray-200 dark:border-slate-700">
        <h3 className="text-gray-900 dark:text-white mb-4">Tendencia de Nóminas (últimos 6 meses)</h3>
        <ResponsiveContainer width="100%" height={300}>
          <BarChart data={monthlyTrend}>
            <CartesianGrid strokeDasharray="3 3" stroke="#374151" opacity={0.1} />
            <XAxis dataKey="month" stroke="#9ca3af" />
            <YAxis stroke="#9ca3af" />
            <Tooltip
              contentStyle={{
                backgroundColor: '#1e293b',
                border: '1px solid #334155',
                borderRadius: '8px',
                color: '#fff'
              }}
              formatter={(value: number) => [`$${value.toLocaleString()}`, 'Total']}
            />
            <Bar dataKey="total" fill="#6366f1" radius={[8, 8, 0, 0]} />
          </BarChart>
        </ResponsiveContainer>
      </div>

      {/* Month Selector */}
      <div className="bg-white dark:bg-slate-800 rounded-xl p-4 border border-gray-200 dark:border-slate-700">
        <div className="flex items-center gap-4">
          <label className="text-sm text-gray-600 dark:text-gray-400">Período:</label>
          <input
            type="month"
            value={selectedMonth}
            onChange={(e) => setSelectedMonth(e.target.value)}
            className="px-4 py-2 bg-gray-50 dark:bg-slate-900 border border-gray-200 dark:border-slate-700 rounded-lg text-gray-900 dark:text-white focus:outline-none focus:ring-2 focus:ring-indigo-500"
          />
        </div>
      </div>

      {/* Payroll Table */}
      <div className="bg-white dark:bg-slate-800 rounded-xl border border-gray-200 dark:border-slate-700 overflow-hidden">
        <table className="w-full">
          <thead className="bg-gray-50 dark:bg-slate-900 border-b border-gray-200 dark:border-slate-700">
            <tr>
              <th className="px-6 py-3 text-left text-xs text-gray-500 dark:text-gray-400 uppercase tracking-wider">
                Empleado
              </th>
              <th className="px-6 py-3 text-left text-xs text-gray-500 dark:text-gray-400 uppercase tracking-wider">
                Departamento
              </th>
              <th className="px-6 py-3 text-left text-xs text-gray-500 dark:text-gray-400 uppercase tracking-wider">
                Salario Base
              </th>
              <th className="px-6 py-3 text-left text-xs text-gray-500 dark:text-gray-400 uppercase tracking-wider">
                Bonus
              </th>
              <th className="px-6 py-3 text-left text-xs text-gray-500 dark:text-gray-400 uppercase tracking-wider">
                Deducciones
              </th>
              <th className="px-6 py-3 text-left text-xs text-gray-500 dark:text-gray-400 uppercase tracking-wider">
                Salario Neto
              </th>
              <th className="px-6 py-3 text-left text-xs text-gray-500 dark:text-gray-400 uppercase tracking-wider">
                Estado
              </th>
              <th className="px-6 py-3 text-left text-xs text-gray-500 dark:text-gray-400 uppercase tracking-wider">
                Fecha Pago
              </th>
            </tr>
          </thead>
          <tbody className="divide-y divide-gray-200 dark:divide-slate-700">
            {payrollData.map((entry) => (
              <tr key={entry.id} className="hover:bg-gray-50 dark:hover:bg-slate-900 transition-colors">
                <td className="px-6 py-4 whitespace-nowrap">
                  <div className="flex items-center gap-3">
                    <div className="w-10 h-10 bg-gradient-to-br from-indigo-500 to-purple-500 rounded-full flex items-center justify-center text-white">
                      {entry.avatar}
                    </div>
                    <p className="text-sm text-gray-900 dark:text-white">{entry.employee}</p>
                  </div>
                </td>
                <td className="px-6 py-4 whitespace-nowrap">
                  <p className="text-sm text-gray-900 dark:text-white">{entry.department}</p>
                </td>
                <td className="px-6 py-4 whitespace-nowrap">
                  <p className="text-sm text-gray-900 dark:text-white">${entry.baseSalary.toLocaleString()}</p>
                </td>
                <td className="px-6 py-4 whitespace-nowrap">
                  <p className="text-sm text-green-600 dark:text-green-400">+${entry.bonus.toLocaleString()}</p>
                </td>
                <td className="px-6 py-4 whitespace-nowrap">
                  <p className="text-sm text-red-600 dark:text-red-400">-${entry.deductions.toLocaleString()}</p>
                </td>
                <td className="px-6 py-4 whitespace-nowrap">
                  <p className="text-gray-900 dark:text-white">${entry.netSalary.toLocaleString()}</p>
                </td>
                <td className="px-6 py-4 whitespace-nowrap">
                  <div className="flex items-center gap-2">
                    {getStatusIcon(entry.status)}
                    <span className={`inline-block px-3 py-1 rounded-full text-xs ${getStatusColor(entry.status)}`}>
                      {getStatusLabel(entry.status)}
                    </span>
                  </div>
                </td>
                <td className="px-6 py-4 whitespace-nowrap">
                  <p className="text-sm text-gray-900 dark:text-white">
                    {new Date(entry.payDate).toLocaleDateString('es-ES')}
                  </p>
                </td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>
    </div>
  );
}
