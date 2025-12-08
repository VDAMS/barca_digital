import { useState } from 'react';
import { FileText, Download, Send, Calendar, DollarSign, Clock, Users, Filter, TrendingUp, BarChart3, FileSpreadsheet, Mail } from 'lucide-react';
import { toast } from 'sonner@2.0.3';

interface BillingData {
  id: string;
  client: string;
  plant: string;
  month: string;
  serviceType: 'Planificado' | 'SPOT';
  totalHours: number;
  totalShifts: number;
  employees: number;
  ratePerHour: number;
  subtotal: number;
  status: 'draft' | 'pending' | 'sent' | 'paid';
}

interface ShiftDetail {
  date: string;
  employee: string;
  role: string;
  shiftType: 'Día' | 'Noche' | 'SPOT';
  hours: number;
  rate: number;
  total: number;
}

const mockBillingData: BillingData[] = [
  {
    id: 'bill-001',
    client: 'CMPC',
    plant: 'Planta Laja',
    month: '2024-12',
    serviceType: 'Planificado',
    totalHours: 384,
    totalShifts: 32,
    employees: 8,
    ratePerHour: 12500,
    subtotal: 4800000,
    status: 'draft',
  },
  {
    id: 'bill-002',
    client: 'Arauco',
    plant: 'Valdivia',
    month: '2024-12',
    serviceType: 'Planificado',
    totalHours: 288,
    totalShifts: 24,
    employees: 6,
    ratePerHour: 13000,
    subtotal: 3744000,
    status: 'draft',
  },
  {
    id: 'bill-003',
    client: 'CMPC',
    plant: 'Planta Laja',
    month: '2024-12',
    serviceType: 'SPOT',
    totalHours: 96,
    totalShifts: 12,
    employees: 4,
    ratePerHour: 15000,
    subtotal: 1440000,
    status: 'pending',
  },
  {
    id: 'bill-004',
    client: 'Arauco',
    plant: 'Constitución',
    month: '2024-11',
    serviceType: 'Planificado',
    totalHours: 360,
    totalShifts: 30,
    employees: 7,
    ratePerHour: 12500,
    subtotal: 4500000,
    status: 'sent',
  },
  {
    id: 'bill-005',
    client: 'CMPC',
    plant: 'Planta Laja',
    month: '2024-11',
    serviceType: 'SPOT',
    totalHours: 72,
    totalShifts: 9,
    employees: 3,
    ratePerHour: 15000,
    subtotal: 1080000,
    status: 'paid',
  },
];

const mockShiftDetails: ShiftDetail[] = [
  { date: '2024-12-01', employee: 'Carlos Muñoz', role: 'Operario', shiftType: 'Día', hours: 12, rate: 12500, total: 150000 },
  { date: '2024-12-01', employee: 'María González', role: 'Supervisor', shiftType: 'Día', hours: 12, rate: 15000, total: 180000 },
  { date: '2024-12-02', employee: 'Pedro Silva', role: 'Operario', shiftType: 'Noche', hours: 12, rate: 13500, total: 162000 },
  { date: '2024-12-02', employee: 'Ana Martínez', role: 'Chofer', shiftType: 'Día', hours: 12, rate: 13000, total: 156000 },
  { date: '2024-12-03', employee: 'Juan Pérez', role: 'Operario', shiftType: 'SPOT', hours: 8, rate: 15000, total: 120000 },
];

export function BillingReports() {
  const [selectedClient, setSelectedClient] = useState('all');
  const [selectedMonth, setSelectedMonth] = useState('2024-12');
  const [selectedServiceType, setSelectedServiceType] = useState<'all' | 'Planificado' | 'SPOT'>('all');
  const [selectedReport, setSelectedReport] = useState<BillingData | null>(null);
  const [showPreview, setShowPreview] = useState(false);

  const clients = ['all', ...Array.from(new Set(mockBillingData.map(b => b.client)))];
  
  const filteredData = mockBillingData.filter(b => {
    const matchesClient = selectedClient === 'all' || b.client === selectedClient;
    const matchesMonth = selectedMonth === 'all' || b.month === selectedMonth;
    const matchesType = selectedServiceType === 'all' || b.serviceType === selectedServiceType;
    return matchesClient && matchesMonth && matchesType;
  });

  const totalRevenue = filteredData.reduce((acc, b) => acc + b.subtotal, 0);
  const totalHours = filteredData.reduce((acc, b) => acc + b.totalHours, 0);
  const totalShifts = filteredData.reduce((acc, b) => acc + b.totalShifts, 0);

  const getStatusBadge = (status: string) => {
    switch (status) {
      case 'draft':
        return <span className="px-3 py-1 bg-gray-100 dark:bg-gray-900/30 text-gray-700 dark:text-gray-400 rounded-full text-xs">Borrador</span>;
      case 'pending':
        return <span className="px-3 py-1 bg-yellow-100 dark:bg-yellow-900/30 text-yellow-700 dark:text-yellow-400 rounded-full text-xs">Pendiente</span>;
      case 'sent':
        return <span className="px-3 py-1 bg-[#2563EB]/10 dark:bg-[#2563EB]/20 text-[#2563EB] dark:text-[#3B82F6] rounded-full text-xs">Enviado</span>;
      case 'paid':
        return <span className="px-3 py-1 bg-green-100 dark:bg-green-900/30 text-green-700 dark:text-green-400 rounded-full text-xs">Pagado</span>;
      default:
        return null;
    }
  };

  const getServiceTypeBadge = (type: string) => {
    if (type === 'SPOT') {
      return <span className="px-2 py-1 bg-[#14B8A6]/10 dark:bg-[#14B8A6]/20 text-[#14B8A6] dark:text-[#2DD4BF] rounded text-xs">⚡ SPOT</span>;
    }
    return <span className="px-2 py-1 bg-[#2563EB]/10 dark:bg-[#2563EB]/20 text-[#2563EB] dark:text-[#3B82F6] rounded text-xs">📋 Planificado</span>;
  };

  const formatCurrency = (amount: number) => {
    return new Intl.NumberFormat('es-CL', {
      style: 'currency',
      currency: 'CLP',
      minimumFractionDigits: 0,
    }).format(amount);
  };

  const exportToExcel = (report: BillingData) => {
    toast.success(`Reporte exportado: ${report.client} - ${report.plant} (${report.month})`);
  };

  const sendByEmail = (report: BillingData) => {
    toast.success(`Reporte enviado por email: ${report.client}`);
  };

  const previewReport = (report: BillingData) => {
    setSelectedReport(report);
    setShowPreview(true);
  };

  return (
    <div className="space-y-6">
      {/* Header */}
      <div className="flex items-center justify-between">
        <div>
          <h2 className="text-gray-900 dark:text-white text-2xl">Reportes de Facturación</h2>
          <p className="text-gray-500 dark:text-gray-400 text-sm mt-1">
            Genera y exporta reportes parametrizables para cierre mensual
          </p>
        </div>
        <button
          onClick={() => toast.success('Generando reporte consolidado...')}
          className="flex items-center gap-2 px-4 py-2 bg-[#2563EB] hover:bg-[#1E40AF] text-white rounded-lg transition-colors"
        >
          <FileText className="w-5 h-5" />
          Reporte Consolidado
        </button>
      </div>

      {/* Stats Cards */}
      <div className="grid grid-cols-1 md:grid-cols-4 gap-4">
        <div className="bg-white dark:bg-slate-800 rounded-xl p-4 border border-gray-200 dark:border-slate-700">
          <div className="flex items-center justify-between">
            <div>
              <p className="text-sm text-gray-500 dark:text-gray-400">Facturación Total</p>
              <p className="text-2xl text-gray-900 dark:text-white mt-1">{formatCurrency(totalRevenue)}</p>
            </div>
            <div className="w-12 h-12 bg-green-100 dark:bg-green-900/30 rounded-lg flex items-center justify-center">
              <DollarSign className="w-6 h-6 text-green-600 dark:text-green-400" />
            </div>
          </div>
        </div>

        <div className="bg-white dark:bg-slate-800 rounded-xl p-4 border border-gray-200 dark:border-slate-700">
          <div className="flex items-center justify-between">
            <div>
              <p className="text-sm text-gray-500 dark:text-gray-400">Horas Totales</p>
              <p className="text-2xl text-gray-900 dark:text-white mt-1">{totalHours}h</p>
            </div>
            <div className="w-12 h-12 bg-[#2563EB]/10 dark:bg-[#2563EB]/20 rounded-lg flex items-center justify-center">
              <Clock className="w-6 h-6 text-[#2563EB] dark:text-[#3B82F6]" />
            </div>
          </div>
        </div>

        <div className="bg-white dark:bg-slate-800 rounded-xl p-4 border border-gray-200 dark:border-slate-700">
          <div className="flex items-center justify-between">
            <div>
              <p className="text-sm text-gray-500 dark:text-gray-400">Turnos Totales</p>
              <p className="text-2xl text-gray-900 dark:text-white mt-1">{totalShifts}</p>
            </div>
            <div className="w-12 h-12 bg-[#14B8A6]/10 dark:bg-[#14B8A6]/20 rounded-lg flex items-center justify-center">
              <Calendar className="w-6 h-6 text-[#14B8A6] dark:text-[#2DD4BF]" />
            </div>
          </div>
        </div>

        <div className="bg-white dark:bg-slate-800 rounded-xl p-4 border border-gray-200 dark:border-slate-700">
          <div className="flex items-center justify-between">
            <div>
              <p className="text-sm text-gray-500 dark:text-gray-400">Reportes</p>
              <p className="text-2xl text-gray-900 dark:text-white mt-1">{filteredData.length}</p>
            </div>
            <div className="w-12 h-12 bg-yellow-100 dark:bg-yellow-900/30 rounded-lg flex items-center justify-center">
              <FileText className="w-6 h-6 text-yellow-600 dark:text-yellow-400" />
            </div>
          </div>
        </div>
      </div>

      {/* Filters */}
      <div className="bg-white dark:bg-slate-800 rounded-xl p-4 border border-gray-200 dark:border-slate-700">
        <div className="flex items-center gap-2 mb-4">
          <Filter className="w-5 h-5 text-gray-500 dark:text-gray-400" />
          <h3 className="text-gray-900 dark:text-white">Filtros</h3>
        </div>
        <div className="grid grid-cols-1 md:grid-cols-3 gap-4">
          <div>
            <label className="block text-sm text-gray-700 dark:text-gray-300 mb-2">Cliente</label>
            <select
              value={selectedClient}
              onChange={(e) => setSelectedClient(e.target.value)}
              className="w-full px-4 py-2 bg-gray-50 dark:bg-slate-900 border border-gray-200 dark:border-slate-700 rounded-lg text-gray-900 dark:text-white"
            >
              <option value="all">Todos los Clientes</option>
              {clients.filter(c => c !== 'all').map(client => (
                <option key={client} value={client}>{client}</option>
              ))}
            </select>
          </div>

          <div>
            <label className="block text-sm text-gray-700 dark:text-gray-300 mb-2">Mes</label>
            <select
              value={selectedMonth}
              onChange={(e) => setSelectedMonth(e.target.value)}
              className="w-full px-4 py-2 bg-gray-50 dark:bg-slate-900 border border-gray-200 dark:border-slate-700 rounded-lg text-gray-900 dark:text-white"
            >
              <option value="all">Todos los Meses</option>
              <option value="2024-12">Diciembre 2024</option>
              <option value="2024-11">Noviembre 2024</option>
              <option value="2024-10">Octubre 2024</option>
            </select>
          </div>

          <div>
            <label className="block text-sm text-gray-700 dark:text-gray-300 mb-2">Tipo de Servicio</label>
            <select
              value={selectedServiceType}
              onChange={(e) => setSelectedServiceType(e.target.value as any)}
              className="w-full px-4 py-2 bg-gray-50 dark:bg-slate-900 border border-gray-200 dark:border-slate-700 rounded-lg text-gray-900 dark:text-white"
            >
              <option value="all">Todos</option>
              <option value="Planificado">Planificado</option>
              <option value="SPOT">SPOT</option>
            </select>
          </div>
        </div>
      </div>

      {/* Reports Table */}
      <div className="bg-white dark:bg-slate-800 rounded-xl border border-gray-200 dark:border-slate-700 overflow-hidden">
        <table className="w-full">
          <thead className="bg-gray-50 dark:bg-slate-900 border-b border-gray-200 dark:border-slate-700">
            <tr>
              <th className="px-6 py-3 text-left text-xs text-gray-500 dark:text-gray-400 uppercase tracking-wider">
                Cliente / Planta
              </th>
              <th className="px-6 py-3 text-left text-xs text-gray-500 dark:text-gray-400 uppercase tracking-wider">
                Período
              </th>
              <th className="px-6 py-3 text-left text-xs text-gray-500 dark:text-gray-400 uppercase tracking-wider">
                Tipo
              </th>
              <th className="px-6 py-3 text-left text-xs text-gray-500 dark:text-gray-400 uppercase tracking-wider">
                Horas / Turnos
              </th>
              <th className="px-6 py-3 text-left text-xs text-gray-500 dark:text-gray-400 uppercase tracking-wider">
                Subtotal
              </th>
              <th className="px-6 py-3 text-left text-xs text-gray-500 dark:text-gray-400 uppercase tracking-wider">
                Estado
              </th>
              <th className="px-6 py-3 text-left text-xs text-gray-500 dark:text-gray-400 uppercase tracking-wider">
                Acciones
              </th>
            </tr>
          </thead>
          <tbody className="divide-y divide-gray-200 dark:divide-slate-700">
            {filteredData.map((report) => (
              <tr key={report.id} className="hover:bg-gray-50 dark:hover:bg-slate-900 transition-colors">
                <td className="px-6 py-4">
                  <div>
                    <p className="text-sm text-gray-900 dark:text-white">{report.client}</p>
                    <p className="text-xs text-gray-500 dark:text-gray-400">{report.plant}</p>
                  </div>
                </td>
                <td className="px-6 py-4">
                  <p className="text-sm text-gray-900 dark:text-white">
                    {new Date(report.month).toLocaleDateString('es-CL', { month: 'long', year: 'numeric' })}
                  </p>
                </td>
                <td className="px-6 py-4">
                  {getServiceTypeBadge(report.serviceType)}
                </td>
                <td className="px-6 py-4">
                  <p className="text-sm text-gray-900 dark:text-white">{report.totalHours}h</p>
                  <p className="text-xs text-gray-500 dark:text-gray-400">{report.totalShifts} turnos • {report.employees} empleados</p>
                </td>
                <td className="px-6 py-4">
                  <p className="text-sm text-gray-900 dark:text-white">{formatCurrency(report.subtotal)}</p>
                  <p className="text-xs text-gray-500 dark:text-gray-400">{formatCurrency(report.ratePerHour)}/h</p>
                </td>
                <td className="px-6 py-4">
                  {getStatusBadge(report.status)}
                </td>
                <td className="px-6 py-4">
                  <div className="flex gap-2">
                    <button
                      onClick={() => previewReport(report)}
                      className="p-2 hover:bg-gray-100 dark:hover:bg-slate-700 rounded-lg transition-colors"
                      title="Vista previa"
                    >
                      <FileText className="w-4 h-4 text-gray-600 dark:text-gray-400" />
                    </button>
                    <button
                      onClick={() => exportToExcel(report)}
                      className="p-2 hover:bg-gray-100 dark:hover:bg-slate-700 rounded-lg transition-colors"
                      title="Exportar a Excel"
                    >
                      <Download className="w-4 h-4 text-gray-600 dark:text-gray-400" />
                    </button>
                    <button
                      onClick={() => sendByEmail(report)}
                      className="p-2 hover:bg-gray-100 dark:hover:bg-slate-700 rounded-lg transition-colors"
                      title="Enviar por email"
                    >
                      <Send className="w-4 h-4 text-gray-600 dark:text-gray-400" />
                    </button>
                  </div>
                </td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>

      {/* Preview Modal */}
      {showPreview && selectedReport && (
        <div className="fixed inset-0 bg-black/50 backdrop-blur-sm flex items-center justify-center z-50 p-4">
          <div className="bg-white dark:bg-slate-800 rounded-xl p-6 max-w-4xl w-full max-h-[90vh] overflow-y-auto border border-gray-200 dark:border-slate-700">
            {/* Header */}
            <div className="flex items-start justify-between mb-6 pb-4 border-b border-gray-200 dark:border-slate-700">
              <div>
                <h3 className="text-2xl text-gray-900 dark:text-white mb-2">
                  Reporte de Facturación
                </h3>
                <div className="flex items-center gap-4 text-sm text-gray-600 dark:text-gray-400">
                  <span>{selectedReport.client}</span>
                  <span>•</span>
                  <span>{selectedReport.plant}</span>
                  <span>•</span>
                  <span>{new Date(selectedReport.month).toLocaleDateString('es-CL', { month: 'long', year: 'numeric' })}</span>
                </div>
              </div>
              <button
                onClick={() => setShowPreview(false)}
                className="text-gray-400 hover:text-gray-600 dark:hover:text-gray-300"
              >
                ✕
              </button>
            </div>

            {/* Resumen */}
            <div className="grid grid-cols-2 md:grid-cols-4 gap-4 mb-6">
              <div className="bg-gray-50 dark:bg-slate-900 rounded-lg p-4">
                <p className="text-sm text-gray-500 dark:text-gray-400 mb-1">Total Horas</p>
                <p className="text-xl text-gray-900 dark:text-white">{selectedReport.totalHours}h</p>
              </div>
              <div className="bg-gray-50 dark:bg-slate-900 rounded-lg p-4">
                <p className="text-sm text-gray-500 dark:text-gray-400 mb-1">Total Turnos</p>
                <p className="text-xl text-gray-900 dark:text-white">{selectedReport.totalShifts}</p>
              </div>
              <div className="bg-gray-50 dark:bg-slate-900 rounded-lg p-4">
                <p className="text-sm text-gray-500 dark:text-gray-400 mb-1">Empleados</p>
                <p className="text-xl text-gray-900 dark:text-white">{selectedReport.employees}</p>
              </div>
              <div className="bg-gray-50 dark:bg-slate-900 rounded-lg p-4">
                <p className="text-sm text-gray-500 dark:text-gray-400 mb-1">Tarifa/Hora</p>
                <p className="text-xl text-gray-900 dark:text-white">{formatCurrency(selectedReport.ratePerHour)}</p>
              </div>
            </div>

            {/* Detalle de turnos */}
            <div className="mb-6">
              <h4 className="text-gray-900 dark:text-white mb-4">Detalle de Servicios</h4>
              <div className="border border-gray-200 dark:border-slate-700 rounded-lg overflow-hidden">
                <table className="w-full text-sm">
                  <thead className="bg-gray-50 dark:bg-slate-900">
                    <tr>
                      <th className="px-4 py-2 text-left text-xs text-gray-500 dark:text-gray-400">Fecha</th>
                      <th className="px-4 py-2 text-left text-xs text-gray-500 dark:text-gray-400">Empleado</th>
                      <th className="px-4 py-2 text-left text-xs text-gray-500 dark:text-gray-400">Rol</th>
                      <th className="px-4 py-2 text-left text-xs text-gray-500 dark:text-gray-400">Turno</th>
                      <th className="px-4 py-2 text-right text-xs text-gray-500 dark:text-gray-400">Horas</th>
                      <th className="px-4 py-2 text-right text-xs text-gray-500 dark:text-gray-400">Tarifa</th>
                      <th className="px-4 py-2 text-right text-xs text-gray-500 dark:text-gray-400">Total</th>
                    </tr>
                  </thead>
                  <tbody className="divide-y divide-gray-200 dark:divide-slate-700">
                    {mockShiftDetails.map((shift, index) => (
                      <tr key={index}>
                        <td className="px-4 py-2 text-gray-900 dark:text-white">
                          {new Date(shift.date).toLocaleDateString('es-CL', { day: '2-digit', month: '2-digit' })}
                        </td>
                        <td className="px-4 py-2 text-gray-900 dark:text-white">{shift.employee}</td>
                        <td className="px-4 py-2 text-gray-600 dark:text-gray-400">{shift.role}</td>
                        <td className="px-4 py-2">
                          <span className={`px-2 py-0.5 rounded text-xs ${
                            shift.shiftType === 'SPOT' 
                              ? 'bg-[#14B8A6]/10 text-[#14B8A6]' 
                              : shift.shiftType === 'Noche'
                              ? 'bg-indigo-100 dark:bg-indigo-900/30 text-indigo-700 dark:text-indigo-400'
                              : 'bg-[#2563EB]/10 text-[#2563EB]'
                          }`}>
                            {shift.shiftType}
                          </span>
                        </td>
                        <td className="px-4 py-2 text-right text-gray-900 dark:text-white">{shift.hours}h</td>
                        <td className="px-4 py-2 text-right text-gray-900 dark:text-white">{formatCurrency(shift.rate)}</td>
                        <td className="px-4 py-2 text-right text-gray-900 dark:text-white">{formatCurrency(shift.total)}</td>
                      </tr>
                    ))}
                  </tbody>
                </table>
              </div>
            </div>

            {/* Total */}
            <div className="bg-gradient-to-br from-[#2563EB] to-[#14B8A6] rounded-lg p-6 text-white">
              <div className="flex items-center justify-between">
                <div>
                  <p className="text-white/80 mb-1">Subtotal a Facturar</p>
                  <p className="text-3xl">{formatCurrency(selectedReport.subtotal)}</p>
                </div>
                {getServiceTypeBadge(selectedReport.serviceType)}
              </div>
            </div>

            {/* Actions */}
            <div className="flex gap-2 mt-6">
              <button
                onClick={() => setShowPreview(false)}
                className="flex-1 px-4 py-2 bg-gray-200 dark:bg-slate-700 text-gray-700 dark:text-gray-300 rounded-lg hover:bg-gray-300 dark:hover:bg-slate-600 transition-colors"
              >
                Cerrar
              </button>
              <button
                onClick={() => exportToExcel(selectedReport)}
                className="flex-1 px-4 py-2 bg-green-600 hover:bg-green-700 text-white rounded-lg transition-colors flex items-center justify-center gap-2"
              >
                <FileSpreadsheet className="w-4 h-4" />
                Exportar Excel
              </button>
              <button
                onClick={() => sendByEmail(selectedReport)}
                className="flex-1 px-4 py-2 bg-[#2563EB] hover:bg-[#1E40AF] text-white rounded-lg transition-colors flex items-center justify-center gap-2"
              >
                <Mail className="w-4 h-4" />
                Enviar por Email
              </button>
            </div>
          </div>
        </div>
      )}

      {/* Empty state */}
      {filteredData.length === 0 && (
        <div className="bg-white dark:bg-slate-800 rounded-xl p-12 text-center border border-gray-200 dark:border-slate-700">
          <BarChart3 className="w-12 h-12 text-gray-400 mx-auto mb-4" />
          <h3 className="text-gray-900 dark:text-white mb-2">No hay reportes</h3>
          <p className="text-gray-500 dark:text-gray-400">
            No se encontraron reportes con los filtros seleccionados
          </p>
        </div>
      )}
    </div>
  );
}
