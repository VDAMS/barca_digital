import { useState } from 'react';
import { FileText, Upload, Download, Eye, Trash2, Search, Filter, File, FolderOpen } from 'lucide-react';

interface Document {
  id: string;
  name: string;
  type: 'contract' | 'payroll' | 'certificate' | 'policy' | 'other';
  employee: string;
  avatar: string;
  uploadDate: string;
  size: string;
  status: 'active' | 'expired' | 'pending';
}

const documents: Document[] = [
  {
    id: '1',
    name: 'Contrato_MariaGonzalez_2024.pdf',
    type: 'contract',
    employee: 'María González',
    avatar: 'MG',
    uploadDate: '2024-01-15',
    size: '2.3 MB',
    status: 'active',
  },
  {
    id: '2',
    name: 'Nomina_Noviembre_2024.pdf',
    type: 'payroll',
    employee: 'Carlos Ruiz',
    avatar: 'CR',
    uploadDate: '2024-11-30',
    size: '156 KB',
    status: 'active',
  },
  {
    id: '3',
    name: 'Certificado_Empleo_AnaMartinez.pdf',
    type: 'certificate',
    employee: 'Ana Martínez',
    avatar: 'AM',
    uploadDate: '2024-10-20',
    size: '89 KB',
    status: 'active',
  },
  {
    id: '4',
    name: 'Politica_Teletrabajo_2024.pdf',
    type: 'policy',
    employee: 'RRHH General',
    avatar: 'RH',
    uploadDate: '2024-03-01',
    size: '540 KB',
    status: 'active',
  },
  {
    id: '5',
    name: 'Contrato_PedroSilva_2023.pdf',
    type: 'contract',
    employee: 'Pedro Silva',
    avatar: 'PS',
    uploadDate: '2023-12-15',
    size: '2.1 MB',
    status: 'expired',
  },
];

export function Documents() {
  const [searchTerm, setSearchTerm] = useState('');
  const [filterType, setFilterType] = useState<'all' | Document['type']>('all');

  const filteredDocuments = documents.filter(doc => {
    const matchesSearch = doc.name.toLowerCase().includes(searchTerm.toLowerCase()) ||
                         doc.employee.toLowerCase().includes(searchTerm.toLowerCase());
    const matchesType = filterType === 'all' || doc.type === filterType;
    return matchesSearch && matchesType;
  });

  const stats = {
    total: documents.length,
    contracts: documents.filter(d => d.type === 'contract').length,
    payrolls: documents.filter(d => d.type === 'payroll').length,
    certificates: documents.filter(d => d.type === 'certificate').length,
  };

  const getTypeLabel = (type: string) => {
    switch (type) {
      case 'contract':
        return 'Contrato';
      case 'payroll':
        return 'Nómina';
      case 'certificate':
        return 'Certificado';
      case 'policy':
        return 'Política';
      case 'other':
        return 'Otro';
      default:
        return type;
    }
  };

  const getTypeColor = (type: string) => {
    switch (type) {
      case 'contract':
        return 'bg-blue-100 dark:bg-blue-900/30 text-blue-700 dark:text-blue-400';
      case 'payroll':
        return 'bg-green-100 dark:bg-green-900/30 text-green-700 dark:text-green-400';
      case 'certificate':
        return 'bg-purple-100 dark:bg-purple-900/30 text-purple-700 dark:text-purple-400';
      case 'policy':
        return 'bg-orange-100 dark:bg-orange-900/30 text-orange-700 dark:text-orange-400';
      default:
        return 'bg-gray-100 dark:bg-gray-900/30 text-gray-700 dark:text-gray-400';
    }
  };

  const getStatusColor = (status: string) => {
    switch (status) {
      case 'active':
        return 'bg-green-100 dark:bg-green-900/30 text-green-700 dark:text-green-400';
      case 'expired':
        return 'bg-red-100 dark:bg-red-900/30 text-red-700 dark:text-red-400';
      case 'pending':
        return 'bg-orange-100 dark:bg-orange-900/30 text-orange-700 dark:text-orange-400';
      default:
        return 'bg-gray-100 dark:bg-gray-900/30 text-gray-700 dark:text-gray-400';
    }
  };

  return (
    <div className="space-y-6">
      {/* Header */}
      <div className="flex items-center justify-between">
        <div>
          <h2 className="text-gray-900 dark:text-white text-2xl">Documentos</h2>
          <p className="text-gray-500 dark:text-gray-400 text-sm mt-1">
            Gestión de documentación laboral
          </p>
        </div>
        
        <button className="flex items-center gap-2 bg-indigo-600 hover:bg-indigo-700 text-white px-4 py-2 rounded-lg transition-colors">
          <Upload className="w-5 h-5" />
          Subir Documento
        </button>
      </div>

      {/* Stats Cards */}
      <div className="grid grid-cols-1 md:grid-cols-4 gap-6">
        <div className="bg-white dark:bg-slate-800 rounded-xl p-6 border border-gray-200 dark:border-slate-700">
          <div className="flex items-start justify-between">
            <div>
              <p className="text-gray-500 dark:text-gray-400 text-sm">Total Documentos</p>
              <p className="text-3xl text-indigo-600 dark:text-indigo-400 mt-2">{stats.total}</p>
            </div>
            <div className="bg-indigo-100 dark:bg-indigo-900/40 p-3 rounded-lg">
              <FileText className="w-6 h-6 text-indigo-600 dark:text-indigo-400" />
            </div>
          </div>
        </div>

        <div className="bg-white dark:bg-slate-800 rounded-xl p-6 border border-gray-200 dark:border-slate-700">
          <div className="flex items-start justify-between">
            <div>
              <p className="text-gray-500 dark:text-gray-400 text-sm">Contratos</p>
              <p className="text-3xl text-blue-600 dark:text-blue-400 mt-2">{stats.contracts}</p>
            </div>
            <div className="bg-blue-100 dark:bg-blue-900/40 p-3 rounded-lg">
              <File className="w-6 h-6 text-blue-600 dark:text-blue-400" />
            </div>
          </div>
        </div>

        <div className="bg-white dark:bg-slate-800 rounded-xl p-6 border border-gray-200 dark:border-slate-700">
          <div className="flex items-start justify-between">
            <div>
              <p className="text-gray-500 dark:text-gray-400 text-sm">Nóminas</p>
              <p className="text-3xl text-green-600 dark:text-green-400 mt-2">{stats.payrolls}</p>
            </div>
            <div className="bg-green-100 dark:bg-green-900/40 p-3 rounded-lg">
              <FolderOpen className="w-6 h-6 text-green-600 dark:text-green-400" />
            </div>
          </div>
        </div>

        <div className="bg-white dark:bg-slate-800 rounded-xl p-6 border border-gray-200 dark:border-slate-700">
          <div className="flex items-start justify-between">
            <div>
              <p className="text-gray-500 dark:text-gray-400 text-sm">Certificados</p>
              <p className="text-3xl text-purple-600 dark:text-purple-400 mt-2">{stats.certificates}</p>
            </div>
            <div className="bg-purple-100 dark:bg-purple-900/40 p-3 rounded-lg">
              <FileText className="w-6 h-6 text-purple-600 dark:text-purple-400" />
            </div>
          </div>
        </div>
      </div>

      {/* Filters */}
      <div className="bg-white dark:bg-slate-800 rounded-xl p-4 border border-gray-200 dark:border-slate-700">
        <div className="flex flex-col md:flex-row gap-4">
          <div className="flex-1 relative">
            <Search className="absolute left-3 top-1/2 transform -translate-y-1/2 w-5 h-5 text-gray-400" />
            <input
              type="text"
              placeholder="Buscar documentos..."
              value={searchTerm}
              onChange={(e) => setSearchTerm(e.target.value)}
              className="w-full pl-10 pr-4 py-2 bg-gray-50 dark:bg-slate-900 border border-gray-200 dark:border-slate-700 rounded-lg text-gray-900 dark:text-white placeholder-gray-400 focus:outline-none focus:ring-2 focus:ring-indigo-500"
            />
          </div>

          <select
            value={filterType}
            onChange={(e) => setFilterType(e.target.value as any)}
            className="px-4 py-2 bg-gray-50 dark:bg-slate-900 border border-gray-200 dark:border-slate-700 rounded-lg text-gray-900 dark:text-white focus:outline-none focus:ring-2 focus:ring-indigo-500"
          >
            <option value="all">Todos los tipos</option>
            <option value="contract">Contratos</option>
            <option value="payroll">Nóminas</option>
            <option value="certificate">Certificados</option>
            <option value="policy">Políticas</option>
            <option value="other">Otros</option>
          </select>
        </div>
      </div>

      {/* Documents List */}
      <div className="bg-white dark:bg-slate-800 rounded-xl border border-gray-200 dark:border-slate-700 overflow-hidden">
        <table className="w-full">
          <thead className="bg-gray-50 dark:bg-slate-900 border-b border-gray-200 dark:border-slate-700">
            <tr>
              <th className="px-6 py-3 text-left text-xs text-gray-500 dark:text-gray-400 uppercase tracking-wider">
                Documento
              </th>
              <th className="px-6 py-3 text-left text-xs text-gray-500 dark:text-gray-400 uppercase tracking-wider">
                Tipo
              </th>
              <th className="px-6 py-3 text-left text-xs text-gray-500 dark:text-gray-400 uppercase tracking-wider">
                Empleado
              </th>
              <th className="px-6 py-3 text-left text-xs text-gray-500 dark:text-gray-400 uppercase tracking-wider">
                Fecha
              </th>
              <th className="px-6 py-3 text-left text-xs text-gray-500 dark:text-gray-400 uppercase tracking-wider">
                Tamaño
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
            {filteredDocuments.map((doc) => (
              <tr key={doc.id} className="hover:bg-gray-50 dark:hover:bg-slate-900 transition-colors">
                <td className="px-6 py-4">
                  <div className="flex items-center gap-3">
                    <div className="bg-indigo-100 dark:bg-indigo-900/40 p-2 rounded-lg">
                      <FileText className="w-5 h-5 text-indigo-600 dark:text-indigo-400" />
                    </div>
                    <p className="text-sm text-gray-900 dark:text-white">{doc.name}</p>
                  </div>
                </td>
                <td className="px-6 py-4 whitespace-nowrap">
                  <span className={`inline-block px-3 py-1 rounded-full text-xs ${getTypeColor(doc.type)}`}>
                    {getTypeLabel(doc.type)}
                  </span>
                </td>
                <td className="px-6 py-4 whitespace-nowrap">
                  <div className="flex items-center gap-2">
                    <div className="w-8 h-8 bg-gradient-to-br from-indigo-500 to-purple-500 rounded-full flex items-center justify-center text-white text-xs">
                      {doc.avatar}
                    </div>
                    <p className="text-sm text-gray-900 dark:text-white">{doc.employee}</p>
                  </div>
                </td>
                <td className="px-6 py-4 whitespace-nowrap">
                  <p className="text-sm text-gray-900 dark:text-white">
                    {new Date(doc.uploadDate).toLocaleDateString('es-ES')}
                  </p>
                </td>
                <td className="px-6 py-4 whitespace-nowrap">
                  <p className="text-sm text-gray-900 dark:text-white">{doc.size}</p>
                </td>
                <td className="px-6 py-4 whitespace-nowrap">
                  <span className={`inline-block px-3 py-1 rounded-full text-xs ${getStatusColor(doc.status)}`}>
                    {doc.status === 'active' ? 'Activo' : doc.status === 'expired' ? 'Expirado' : 'Pendiente'}
                  </span>
                </td>
                <td className="px-6 py-4 whitespace-nowrap">
                  <div className="flex gap-2">
                    <button className="p-2 hover:bg-gray-100 dark:hover:bg-slate-700 rounded-lg transition-colors">
                      <Eye className="w-4 h-4 text-gray-600 dark:text-gray-400" />
                    </button>
                    <button className="p-2 hover:bg-gray-100 dark:hover:bg-slate-700 rounded-lg transition-colors">
                      <Download className="w-4 h-4 text-gray-600 dark:text-gray-400" />
                    </button>
                    <button className="p-2 hover:bg-gray-100 dark:hover:bg-slate-700 rounded-lg transition-colors">
                      <Trash2 className="w-4 h-4 text-red-600 dark:text-red-400" />
                    </button>
                  </div>
                </td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>
    </div>
  );
}
