import { useState } from 'react';
import { BarChart3, Download, Calendar, Filter, TrendingUp, Users, DollarSign, Clock } from 'lucide-react';
import { LineChart, Line, BarChart, Bar, PieChart, Pie, Cell, XAxis, YAxis, CartesianGrid, Tooltip, ResponsiveContainer, Legend } from 'recharts';

const headcountTrend = [
  { month: 'Ene', empleados: 210, nuevos: 8, salidas: 3 },
  { month: 'Feb', empleados: 215, nuevos: 10, salidas: 5 },
  { month: 'Mar', empleados: 220, nuevos: 12, salidas: 7 },
  { month: 'Abr', empleados: 225, nuevos: 9, salidas: 4 },
  { month: 'May', empleados: 232, nuevos: 11, salidas: 4 },
  { month: 'Jun', empleados: 239, nuevos: 13, salidas: 6 },
  { month: 'Jul', empleados: 244, nuevos: 8, salidas: 3 },
  { month: 'Ago', empleados: 248, nuevos: 7, salidas: 3 },
];

const departmentDistribution = [
  { name: 'Tecnología', value: 68, color: '#6366f1' },
  { name: 'Ventas', value: 52, color: '#10b981' },
  { name: 'Operaciones', value: 45, color: '#06b6d4' },
  { name: 'Marketing', value: 34, color: '#f59e0b' },
  { name: 'Finanzas', value: 31, color: '#8b5cf6' },
  { name: 'RRHH', value: 18, color: '#ec4899' },
];

const attendanceData = [
  { semana: 'S1', asistencia: 94, tarde: 4, ausente: 2 },
  { semana: 'S2', asistencia: 92, tarde: 6, ausente: 2 },
  { semana: 'S3', asistencia: 95, tarde: 3, ausente: 2 },
  { semana: 'S4', asistencia: 93, tarde: 5, ausente: 2 },
];

const payrollTrend = [
  { mes: 'Ene', total: 442000, promedio: 2105 },
  { mes: 'Feb', total: 445000, promedio: 2070 },
  { mes: 'Mar', total: 448000, promedio: 2036 },
  { mes: 'Abr', total: 452000, promedio: 2009 },
  { mes: 'May', total: 456000, promedio: 1966 },
  { mes: 'Jun', total: 458000, promedio: 1916 },
];

const reportTemplates = [
  {
    id: 1,
    name: 'Reporte de Plantilla',
    description: 'Evolución de empleados, altas y bajas',
    icon: Users,
    color: 'blue',
  },
  {
    id: 2,
    name: 'Reporte de Asistencia',
    description: 'Análisis de asistencia y puntualidad',
    icon: Clock,
    color: 'green',
  },
  {
    id: 3,
    name: 'Reporte de Nóminas',
    description: 'Costos salariales y tendencias',
    icon: DollarSign,
    color: 'purple',
  },
  {
    id: 4,
    name: 'Reporte de Desempeño',
    description: 'Evaluaciones y métricas de rendimiento',
    icon: TrendingUp,
    color: 'orange',
  },
];

export function Reports() {
  const [selectedPeriod, setSelectedPeriod] = useState('2024');
  const [selectedReport, setSelectedReport] = useState<number | null>(1);

  return (
    <div className="space-y-6">
      {/* Header */}
      <div className="flex items-center justify-between">
        <div>
          <h2 className="text-gray-900 dark:text-white text-2xl">Informes y Analytics</h2>
          <p className="text-gray-500 dark:text-gray-400 text-sm mt-1">
            Análisis y reportes de recursos humanos
          </p>
        </div>
        
        <button className="flex items-center gap-2 bg-indigo-600 hover:bg-indigo-700 text-white px-4 py-2 rounded-lg transition-colors">
          <Download className="w-5 h-5" />
          Exportar Reporte
        </button>
      </div>

      {/* Period Selector */}
      <div className="bg-white dark:bg-slate-800 rounded-xl p-4 border border-gray-200 dark:border-slate-700">
        <div className="flex items-center gap-4">
          <Calendar className="w-5 h-5 text-gray-400" />
          <select
            value={selectedPeriod}
            onChange={(e) => setSelectedPeriod(e.target.value)}
            className="px-4 py-2 bg-gray-50 dark:bg-slate-900 border border-gray-200 dark:border-slate-700 rounded-lg text-gray-900 dark:text-white focus:outline-none focus:ring-2 focus:ring-indigo-500"
          >
            <option value="2024">Año 2024</option>
            <option value="2023">Año 2023</option>
            <option value="q4-2024">Q4 2024</option>
            <option value="q3-2024">Q3 2024</option>
          </select>
        </div>
      </div>

      {/* Report Templates */}
      <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-4 gap-6">
        {reportTemplates.map((template) => (
          <button
            key={template.id}
            onClick={() => setSelectedReport(template.id)}
            className={`text-left p-6 rounded-xl border-2 transition-all ${
              selectedReport === template.id
                ? 'border-indigo-500 bg-indigo-50 dark:bg-indigo-900/20'
                : 'border-gray-200 dark:border-slate-700 bg-white dark:bg-slate-800 hover:border-indigo-300 dark:hover:border-indigo-700'
            }`}
          >
            <div className={`w-12 h-12 rounded-lg flex items-center justify-center mb-4 ${
              template.color === 'blue' ? 'bg-blue-100 dark:bg-blue-900/40' :
              template.color === 'green' ? 'bg-green-100 dark:bg-green-900/40' :
              template.color === 'purple' ? 'bg-purple-100 dark:bg-purple-900/40' :
              'bg-orange-100 dark:bg-orange-900/40'
            }`}>
              <template.icon className={`w-6 h-6 ${
                template.color === 'blue' ? 'text-blue-600 dark:text-blue-400' :
                template.color === 'green' ? 'text-green-600 dark:text-green-400' :
                template.color === 'purple' ? 'text-purple-600 dark:text-purple-400' :
                'text-orange-600 dark:text-orange-400'
              }`} />
            </div>
            <h3 className="text-gray-900 dark:text-white mb-2">{template.name}</h3>
            <p className="text-sm text-gray-500 dark:text-gray-400">{template.description}</p>
          </button>
        ))}
      </div>

      {/* Report Content */}
      {selectedReport === 1 && (
        <div className="space-y-6">
          {/* Headcount Trend */}
          <div className="bg-white dark:bg-slate-800 rounded-xl p-6 border border-gray-200 dark:border-slate-700">
            <h3 className="text-gray-900 dark:text-white mb-4">Evolución de Plantilla</h3>
            <ResponsiveContainer width="100%" height={300}>
              <LineChart data={headcountTrend}>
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
                />
                <Legend />
                <Line type="monotone" dataKey="empleados" stroke="#6366f1" strokeWidth={2} name="Total Empleados" />
                <Line type="monotone" dataKey="nuevos" stroke="#10b981" strokeWidth={2} name="Nuevos Ingresos" />
                <Line type="monotone" dataKey="salidas" stroke="#ef4444" strokeWidth={2} name="Salidas" />
              </LineChart>
            </ResponsiveContainer>
          </div>

          {/* Department Distribution */}
          <div className="bg-white dark:bg-slate-800 rounded-xl p-6 border border-gray-200 dark:border-slate-700">
            <h3 className="text-gray-900 dark:text-white mb-4">Distribución por Departamento</h3>
            <ResponsiveContainer width="100%" height={300}>
              <PieChart>
                <Pie
                  data={departmentDistribution}
                  cx="50%"
                  cy="50%"
                  labelLine={false}
                  label={({ name, percent }) => `${name} ${(percent * 100).toFixed(0)}%`}
                  outerRadius={100}
                  fill="#8884d8"
                  dataKey="value"
                >
                  {departmentDistribution.map((entry, index) => (
                    <Cell key={`cell-${index}`} fill={entry.color} />
                  ))}
                </Pie>
                <Tooltip
                  contentStyle={{
                    backgroundColor: '#1e293b',
                    border: '1px solid #334155',
                    borderRadius: '8px',
                    color: '#fff'
                  }}
                />
              </PieChart>
            </ResponsiveContainer>
          </div>
        </div>
      )}

      {selectedReport === 2 && (
        <div className="bg-white dark:bg-slate-800 rounded-xl p-6 border border-gray-200 dark:border-slate-700">
          <h3 className="text-gray-900 dark:text-white mb-4">Análisis de Asistencia Semanal</h3>
          <ResponsiveContainer width="100%" height={300}>
            <BarChart data={attendanceData}>
              <CartesianGrid strokeDasharray="3 3" stroke="#374151" opacity={0.1} />
              <XAxis dataKey="semana" stroke="#9ca3af" />
              <YAxis stroke="#9ca3af" />
              <Tooltip
                contentStyle={{
                  backgroundColor: '#1e293b',
                  border: '1px solid #334155',
                  borderRadius: '8px',
                  color: '#fff'
                }}
              />
              <Legend />
              <Bar dataKey="asistencia" fill="#10b981" name="Asistencia %" radius={[8, 8, 0, 0]} />
              <Bar dataKey="tarde" fill="#f59e0b" name="Tarde %" radius={[8, 8, 0, 0]} />
              <Bar dataKey="ausente" fill="#ef4444" name="Ausente %" radius={[8, 8, 0, 0]} />
            </BarChart>
          </ResponsiveContainer>
        </div>
      )}

      {selectedReport === 3 && (
        <div className="bg-white dark:bg-slate-800 rounded-xl p-6 border border-gray-200 dark:border-slate-700">
          <h3 className="text-gray-900 dark:text-white mb-4">Evolución de Costos Salariales</h3>
          <ResponsiveContainer width="100%" height={300}>
            <BarChart data={payrollTrend}>
              <CartesianGrid strokeDasharray="3 3" stroke="#374151" opacity={0.1} />
              <XAxis dataKey="mes" stroke="#9ca3af" />
              <YAxis stroke="#9ca3af" />
              <Tooltip
                contentStyle={{
                  backgroundColor: '#1e293b',
                  border: '1px solid #334155',
                  borderRadius: '8px',
                  color: '#fff'
                }}
                formatter={(value: number, name: string) => [
                  name === 'total' ? `$${value.toLocaleString()}` : `$${value}`,
                  name === 'total' ? 'Total Nómina' : 'Salario Promedio'
                ]}
              />
              <Legend />
              <Bar dataKey="total" fill="#8b5cf6" name="Total Nómina" radius={[8, 8, 0, 0]} />
            </BarChart>
          </ResponsiveContainer>
        </div>
      )}

      {selectedReport === 4 && (
        <div className="bg-white dark:bg-slate-800 rounded-xl p-6 border border-gray-200 dark:border-slate-700">
          <h3 className="text-gray-900 dark:text-white mb-6">Métricas de Desempeño</h3>
          <div className="grid grid-cols-1 md:grid-cols-3 gap-6">
            <div className="text-center p-6 bg-gray-50 dark:bg-slate-900 rounded-lg">
              <p className="text-gray-500 dark:text-gray-400 text-sm mb-2">Puntuación Media</p>
              <p className="text-4xl text-indigo-600 dark:text-indigo-400">4.65</p>
              <p className="text-xs text-green-600 dark:text-green-400 mt-2">+0.15 vs trimestre anterior</p>
            </div>
            <div className="text-center p-6 bg-gray-50 dark:bg-slate-900 rounded-lg">
              <p className="text-gray-500 dark:text-gray-400 text-sm mb-2">Evaluaciones Completadas</p>
              <p className="text-4xl text-green-600 dark:text-green-400">87%</p>
              <p className="text-xs text-gray-500 dark:text-gray-400 mt-2">216 de 248 empleados</p>
            </div>
            <div className="text-center p-6 bg-gray-50 dark:bg-slate-900 rounded-lg">
              <p className="text-gray-500 dark:text-gray-400 text-sm mb-2">Top Performers</p>
              <p className="text-4xl text-yellow-600 dark:text-yellow-400">42</p>
              <p className="text-xs text-gray-500 dark:text-gray-400 mt-2">≥ 4.5 puntos</p>
            </div>
          </div>
        </div>
      )}

      {/* Summary Stats */}
      <div className="grid grid-cols-1 md:grid-cols-4 gap-6">
        <div className="bg-white dark:bg-slate-800 rounded-xl p-6 border border-gray-200 dark:border-slate-700">
          <p className="text-gray-500 dark:text-gray-400 text-sm mb-2">Tasa de Crecimiento</p>
          <p className="text-2xl text-green-600 dark:text-green-400">+18.1%</p>
          <p className="text-xs text-gray-500 dark:text-gray-400 mt-1">vs año anterior</p>
        </div>

        <div className="bg-white dark:bg-slate-800 rounded-xl p-6 border border-gray-200 dark:border-slate-700">
          <p className="text-gray-500 dark:text-gray-400 text-sm mb-2">Tasa de Rotación</p>
          <p className="text-2xl text-blue-600 dark:text-blue-400">4.2%</p>
          <p className="text-xs text-gray-500 dark:text-gray-400 mt-1">Por debajo del promedio</p>
        </div>

        <div className="bg-white dark:bg-slate-800 rounded-xl p-6 border border-gray-200 dark:border-slate-700">
          <p className="text-gray-500 dark:text-gray-400 text-sm mb-2">Satisfacción</p>
          <p className="text-2xl text-purple-600 dark:text-purple-400">8.7/10</p>
          <p className="text-xs text-gray-500 dark:text-gray-400 mt-1">Encuesta trimestral</p>
        </div>

        <div className="bg-white dark:bg-slate-800 rounded-xl p-6 border border-gray-200 dark:border-slate-700">
          <p className="text-gray-500 dark:text-gray-400 text-sm mb-2">Tiempo Medio Contratación</p>
          <p className="text-2xl text-orange-600 dark:text-orange-400">23 días</p>
          <p className="text-xs text-gray-500 dark:text-gray-400 mt-1">-5 días vs Q3</p>
        </div>
      </div>
    </div>
  );
}
