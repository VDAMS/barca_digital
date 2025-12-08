import { useState } from 'react';
import { Search, Filter, Plus, Users, AlertCircle, CheckCircle, MoreVertical, Edit, Trash2, UserPlus, MapPin } from 'lucide-react';

interface CrewMember {
  id: string;
  name: string;
  role: string;
  avatar?: string;
}

interface Crew {
  id: string;
  name: string;
  totalMembers: number;
  currentMembers: number;
  members: CrewMember[];
  status: 'complete' | 'vacant' | 'operating';
  location?: string;
  vacancies?: number;
}

const crewsData: Crew[] = [
  {
    id: '1',
    name: 'Licencel',
    totalMembers: 50,
    currentMembers: 49,
    status: 'vacant',
    location: 'Santiago',
    vacancies: 1,
    members: [
      { id: '1', name: 'José Figueroa', role: 'Jefe de Cuadrilla' },
      { id: '2', name: 'Eduardo Molina', role: 'Asistente' },
      { id: '3', name: 'Cristina Oliva Fuentes Bravo', role: 'Conductor' },
      { id: '4', name: 'Manuel Morales', role: 'Operario' },
    ],
  },
  {
    id: '2',
    name: 'Valdivia',
    totalMembers: 50,
    currentMembers: 50,
    status: 'complete',
    location: 'Valdivia',
    members: [
      { id: '1', name: 'Nicolás Olafe', role: 'Supervisor' },
      { id: '2', name: 'Alexis Reyes', role: 'Operario' },
      { id: '3', name: 'Jorge Cerna', role: 'Asistente' },
      { id: '4', name: 'Eduardo Vera', role: 'Ayudante' },
      { id: '5', name: 'Carlos Olmedo', role: 'Conductor' },
    ],
  },
  {
    id: '3',
    name: 'Coronel',
    totalMembers: 50,
    currentMembers: 50,
    status: 'complete',
    location: 'Coronel',
    members: [
      { id: '1', name: 'Pedro González', role: 'Jefe de Cuadrilla' },
      { id: '2', name: 'Luis Martínez', role: 'Conductor' },
      { id: '3', name: 'Ana Torres', role: 'Operario' },
    ],
  },
];

const resources = [
  { id: '1', name: 'Colorado V3-LYHC-95', type: 'Camioneta Oficina', status: 'available' },
];

export function CrewManagement() {
  const [searchTerm, setSearchTerm] = useState('');
  const [filterStatus, setFilterStatus] = useState<'all' | 'complete' | 'vacant'>('all');

  const filteredCrews = crewsData.filter(crew => {
    const matchesSearch = crew.name.toLowerCase().includes(searchTerm.toLowerCase());
    const matchesFilter = filterStatus === 'all' || crew.status === filterStatus;
    return matchesSearch && matchesFilter;
  });

  const totalCrews = crewsData.length;
  const totalVacancies = crewsData.reduce((sum, crew) => sum + (crew.vacancies || 0), 0);
  const completeCrews = crewsData.filter(c => c.status === 'complete').length;

  return (
    <div className="space-y-6">
      {/* Header Section */}
      <div className="flex items-center justify-between">
        <div>
          <h2 className="text-gray-900 dark:text-white text-2xl">Gestión de Cuadrillas</h2>
          <p className="text-gray-500 dark:text-gray-400 text-sm mt-1">
            Gestión Operativa en Tiempo Real
          </p>
        </div>
        
        <button className="flex items-center gap-2 bg-blue-600 hover:bg-blue-700 text-white px-4 py-2 rounded-lg transition-colors">
          <Plus className="w-5 h-5" />
          Nueva Cuadrilla
        </button>
      </div>

      {/* Stats Cards */}
      <div className="grid grid-cols-1 md:grid-cols-3 gap-6">
        <div className="bg-white dark:bg-slate-800 rounded-xl p-6 border border-gray-200 dark:border-slate-700">
          <div className="flex items-start justify-between">
            <div>
              <p className="text-gray-500 dark:text-gray-400 text-sm">Cuadrillas Activas</p>
              <p className="text-3xl text-blue-600 dark:text-blue-400 mt-2">{totalCrews}</p>
              <p className="text-xs text-gray-500 dark:text-gray-400 mt-1">
                {completeCrews} completas
              </p>
            </div>
            <div className="bg-blue-100 dark:bg-blue-900/40 p-3 rounded-lg">
              <Users className="w-6 h-6 text-blue-600 dark:text-blue-400" />
            </div>
          </div>
        </div>

        <div className="bg-white dark:bg-slate-800 rounded-xl p-6 border border-gray-200 dark:border-slate-700">
          <div className="flex items-start justify-between">
            <div>
              <p className="text-gray-500 dark:text-gray-400 text-sm">Vacantes Totales</p>
              <p className="text-3xl text-orange-600 dark:text-orange-400 mt-2">{totalVacancies}</p>
              <p className="text-xs text-gray-500 dark:text-gray-400 mt-1">
                Posiciones abiertas
              </p>
            </div>
            <div className="bg-orange-100 dark:bg-orange-900/40 p-3 rounded-lg">
              <AlertCircle className="w-6 h-6 text-orange-600 dark:text-orange-400" />
            </div>
          </div>
        </div>

        <div className="bg-white dark:bg-slate-800 rounded-xl p-6 border border-gray-200 dark:border-slate-700">
          <div className="flex items-start justify-between">
            <div>
              <p className="text-gray-500 dark:text-gray-400 text-sm">Total Trabajadores</p>
              <p className="text-3xl text-green-600 dark:text-green-400 mt-2">
                {crewsData.reduce((sum, crew) => sum + crew.currentMembers, 0)}
              </p>
              <p className="text-xs text-gray-500 dark:text-gray-400 mt-1">
                Personal activo
              </p>
            </div>
            <div className="bg-green-100 dark:bg-green-900/40 p-3 rounded-lg">
              <CheckCircle className="w-6 h-6 text-green-600 dark:text-green-400" />
            </div>
          </div>
        </div>
      </div>

      {/* Filters and Search */}
      <div className="bg-white dark:bg-slate-800 rounded-xl p-4 border border-gray-200 dark:border-slate-700">
        <div className="flex flex-col md:flex-row gap-4">
          <div className="flex-1 relative">
            <Search className="absolute left-3 top-1/2 transform -translate-y-1/2 w-5 h-5 text-gray-400" />
            <input
              type="text"
              placeholder="Buscar cuadrilla..."
              value={searchTerm}
              onChange={(e) => setSearchTerm(e.target.value)}
              className="w-full pl-10 pr-4 py-2 bg-gray-50 dark:bg-slate-900 border border-gray-200 dark:border-slate-700 rounded-lg text-gray-900 dark:text-white placeholder-gray-400 focus:outline-none focus:ring-2 focus:ring-blue-500"
            />
          </div>
          
          <div className="flex gap-2">
            <button
              onClick={() => setFilterStatus('all')}
              className={`px-4 py-2 rounded-lg transition-all ${
                filterStatus === 'all'
                  ? 'bg-blue-600 text-white'
                  : 'bg-gray-100 dark:bg-slate-700 text-gray-600 dark:text-gray-400 hover:bg-gray-200 dark:hover:bg-slate-600'
              }`}
            >
              Todas
            </button>
            <button
              onClick={() => setFilterStatus('complete')}
              className={`px-4 py-2 rounded-lg transition-all ${
                filterStatus === 'complete'
                  ? 'bg-green-600 text-white'
                  : 'bg-gray-100 dark:bg-slate-700 text-gray-600 dark:text-gray-400 hover:bg-gray-200 dark:hover:bg-slate-600'
              }`}
            >
              Completas
            </button>
            <button
              onClick={() => setFilterStatus('vacant')}
              className={`px-4 py-2 rounded-lg transition-all ${
                filterStatus === 'vacant'
                  ? 'bg-orange-600 text-white'
                  : 'bg-gray-100 dark:bg-slate-700 text-gray-600 dark:text-gray-400 hover:bg-gray-200 dark:hover:bg-slate-600'
              }`}
            >
              Con Vacantes
            </button>
          </div>
        </div>
      </div>

      {/* Crews List */}
      <div className="space-y-4">
        {filteredCrews.map((crew) => (
          <div
            key={crew.id}
            className="bg-white dark:bg-slate-800 rounded-xl border border-gray-200 dark:border-slate-700 overflow-hidden hover:shadow-lg transition-shadow"
          >
            {/* Crew Header */}
            <div className="p-6 border-b border-gray-200 dark:border-slate-700">
              <div className="flex items-start justify-between">
                <div className="flex items-start gap-4 flex-1">
                  <div className="bg-blue-100 dark:bg-blue-900/40 p-3 rounded-lg">
                    <Users className="w-6 h-6 text-blue-600 dark:text-blue-400" />
                  </div>
                  
                  <div className="flex-1">
                    <div className="flex items-center gap-3">
                      <h3 className="text-gray-900 dark:text-white text-xl">{crew.name}</h3>
                      {crew.status === 'complete' ? (
                        <span className="flex items-center gap-1 px-3 py-1 bg-green-100 dark:bg-green-900/30 text-green-700 dark:text-green-400 rounded-full text-xs">
                          <CheckCircle className="w-3 h-3" />
                          Completa
                        </span>
                      ) : (
                        <span className="flex items-center gap-1 px-3 py-1 bg-orange-100 dark:bg-orange-900/30 text-orange-700 dark:text-orange-400 rounded-full text-xs">
                          <AlertCircle className="w-3 h-3" />
                          {crew.vacancies} Vacante{crew.vacancies !== 1 ? 's' : ''}
                        </span>
                      )}
                    </div>
                    
                    <div className="flex items-center gap-4 mt-2">
                      <span className="text-sm text-gray-500 dark:text-gray-400 flex items-center gap-1">
                        <Users className="w-4 h-4" />
                        {crew.currentMembers}/{crew.totalMembers} miembros
                      </span>
                      {crew.location && (
                        <span className="text-sm text-gray-500 dark:text-gray-400 flex items-center gap-1">
                          <MapPin className="w-4 h-4" />
                          {crew.location}
                        </span>
                      )}
                    </div>

                    {/* Progress Bar */}
                    <div className="mt-3">
                      <div className="w-full bg-gray-200 dark:bg-slate-700 rounded-full h-2">
                        <div
                          className={`h-2 rounded-full transition-all ${
                            crew.status === 'complete'
                              ? 'bg-green-500'
                              : 'bg-orange-500'
                          }`}
                          style={{ width: `${(crew.currentMembers / crew.totalMembers) * 100}%` }}
                        />
                      </div>
                    </div>
                  </div>
                </div>

                {/* Actions */}
                <div className="flex items-center gap-2">
                  {crew.status === 'vacant' && (
                    <button className="flex items-center gap-2 px-3 py-2 bg-blue-600 hover:bg-blue-700 text-white rounded-lg transition-colors text-sm">
                      <UserPlus className="w-4 h-4" />
                      Agregar Personal
                    </button>
                  )}
                  <button className="p-2 hover:bg-gray-100 dark:hover:bg-slate-700 rounded-lg transition-colors">
                    <Edit className="w-4 h-4 text-gray-600 dark:text-gray-400" />
                  </button>
                  <button className="p-2 hover:bg-gray-100 dark:hover:bg-slate-700 rounded-lg transition-colors">
                    <MoreVertical className="w-4 h-4 text-gray-600 dark:text-gray-400" />
                  </button>
                </div>
              </div>
            </div>

            {/* Members List */}
            <div className="p-6">
              <p className="text-sm text-gray-500 dark:text-gray-400 mb-3">Miembros de la Cuadrilla</p>
              <div className="flex flex-wrap gap-2">
                {crew.members.map((member) => (
                  <div
                    key={member.id}
                    className="flex items-center gap-2 px-3 py-2 bg-gray-100 dark:bg-slate-700 rounded-lg border border-gray-200 dark:border-slate-600 hover:bg-gray-200 dark:hover:bg-slate-600 transition-colors group"
                  >
                    <div className="w-8 h-8 bg-gradient-to-br from-blue-500 to-purple-500 rounded-full flex items-center justify-center text-white text-xs">
                      {member.name.split(' ').map(n => n[0]).join('').substring(0, 2).toUpperCase()}
                    </div>
                    <div>
                      <p className="text-sm text-gray-900 dark:text-white">{member.name}</p>
                      <p className="text-xs text-gray-500 dark:text-gray-400">{member.role}</p>
                    </div>
                    <button className="ml-2 opacity-0 group-hover:opacity-100 transition-opacity">
                      <Trash2 className="w-3 h-3 text-red-500" />
                    </button>
                  </div>
                ))}
                
                {crew.status === 'vacant' && (
                  <button className="flex items-center gap-2 px-3 py-2 border-2 border-dashed border-gray-300 dark:border-slate-600 rounded-lg hover:border-blue-500 dark:hover:border-blue-500 hover:bg-blue-50 dark:hover:bg-blue-900/20 transition-all text-gray-500 dark:text-gray-400 hover:text-blue-600 dark:hover:text-blue-400">
                    <Plus className="w-4 h-4" />
                    <span className="text-sm">Agregar miembro</span>
                  </button>
                )}
              </div>
            </div>
          </div>
        ))}
      </div>

      {/* Resources Section */}
      <div className="bg-white dark:bg-slate-800 rounded-xl border border-gray-200 dark:border-slate-700 overflow-hidden">
        <div className="p-6 border-b border-gray-200 dark:border-slate-700">
          <h3 className="text-gray-900 dark:text-white text-lg">Recursos Asignados</h3>
        </div>
        
        <div className="p-6">
          {resources.map((resource) => (
            <div
              key={resource.id}
              className="flex items-center justify-between p-4 bg-gray-50 dark:bg-slate-900 rounded-lg border border-gray-200 dark:border-slate-700"
            >
              <div className="flex items-center gap-3">
                <div className="bg-cyan-100 dark:bg-cyan-900/40 p-2 rounded-lg">
                  <MapPin className="w-5 h-5 text-cyan-600 dark:text-cyan-400" />
                </div>
                <div>
                  <p className="text-gray-900 dark:text-white">{resource.name}</p>
                  <p className="text-sm text-gray-500 dark:text-gray-400">{resource.type}</p>
                </div>
              </div>
              
              <span className="px-3 py-1 bg-green-100 dark:bg-green-900/30 text-green-700 dark:text-green-400 rounded-full text-sm">
                Operativo
              </span>
            </div>
          ))}
        </div>
      </div>
    </div>
  );
}
