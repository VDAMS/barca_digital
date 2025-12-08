import { Users, ChevronDown, ChevronRight, Building2 } from 'lucide-react';
import { useState } from 'react';

interface OrgNode {
  id: string;
  name: string;
  position: string;
  department: string;
  avatar: string;
  email: string;
  team?: number;
  children?: OrgNode[];
}

const orgData: OrgNode = {
  id: '1',
  name: 'Roberto Díaz',
  position: 'CEO',
  department: 'Dirección',
  avatar: 'RD',
  email: 'roberto.diaz@company.com',
  team: 248,
  children: [
    {
      id: '2',
      name: 'Ana Martínez',
      position: 'HR Director',
      department: 'RRHH',
      avatar: 'AM',
      email: 'ana.martinez@company.com',
      team: 18,
      children: [
        {
          id: '21',
          name: 'Laura Gómez',
          position: 'HR Manager',
          department: 'RRHH',
          avatar: 'LG',
          email: 'laura.gomez@company.com',
          team: 8,
        },
      ],
    },
    {
      id: '3',
      name: 'Carlos Ruiz',
      position: 'CTO',
      department: 'Tecnología',
      avatar: 'CR',
      email: 'carlos.ruiz@company.com',
      team: 68,
      children: [
        {
          id: '31',
          name: 'María González',
          position: 'Engineering Manager',
          department: 'Tecnología',
          avatar: 'MG',
          email: 'maria.gonzalez@company.com',
          team: 25,
        },
        {
          id: '32',
          name: 'Javier Moreno',
          position: 'DevOps Lead',
          department: 'Tecnología',
          avatar: 'JM',
          email: 'javier.moreno@company.com',
          team: 12,
        },
      ],
    },
    {
      id: '4',
      name: 'Pedro Silva',
      position: 'Sales Director',
      department: 'Ventas',
      avatar: 'PS',
      email: 'pedro.silva@company.com',
      team: 52,
      children: [
        {
          id: '41',
          name: 'Elena Torres',
          position: 'Sales Manager',
          department: 'Ventas',
          avatar: 'ET',
          email: 'elena.torres@company.com',
          team: 20,
        },
      ],
    },
    {
      id: '5',
      name: 'Isabel López',
      position: 'CFO',
      department: 'Finanzas',
      avatar: 'IL',
      email: 'isabel.lopez@company.com',
      team: 31,
      children: [
        {
          id: '51',
          name: 'Miguel Sánchez',
          position: 'Accounting Manager',
          department: 'Finanzas',
          avatar: 'MS',
          email: 'miguel.sanchez@company.com',
          team: 15,
        },
      ],
    },
  ],
};

function OrgNodeCard({ node, level = 0 }: { node: OrgNode; level?: number }) {
  const [isExpanded, setIsExpanded] = useState(level < 2);

  return (
    <div className="flex flex-col items-center">
      {/* Node Card */}
      <div className="relative">
        <div className="bg-white dark:bg-slate-800 rounded-xl p-4 border-2 border-gray-200 dark:border-slate-700 hover:border-indigo-500 dark:hover:border-indigo-500 transition-all shadow-lg min-w-[280px]">
          <div className="flex items-start gap-3">
            <div className="w-12 h-12 bg-gradient-to-br from-indigo-500 to-purple-500 rounded-full flex items-center justify-center text-white flex-shrink-0">
              {node.avatar}
            </div>
            
            <div className="flex-1 min-w-0">
              <h3 className="text-gray-900 dark:text-white truncate">{node.name}</h3>
              <p className="text-sm text-gray-600 dark:text-gray-400 truncate">{node.position}</p>
              <p className="text-xs text-gray-500 dark:text-gray-500 mt-1 truncate">{node.email}</p>
              
              {node.team && (
                <div className="flex items-center gap-1 mt-2">
                  <Users className="w-3 h-3 text-indigo-600 dark:text-indigo-400" />
                  <span className="text-xs text-indigo-600 dark:text-indigo-400">
                    {node.team} personas
                  </span>
                </div>
              )}
            </div>
          </div>

          {node.children && node.children.length > 0 && (
            <button
              onClick={() => setIsExpanded(!isExpanded)}
              className="absolute -bottom-3 left-1/2 transform -translate-x-1/2 bg-indigo-600 hover:bg-indigo-700 text-white p-1 rounded-full transition-colors"
            >
              {isExpanded ? (
                <ChevronDown className="w-4 h-4" />
              ) : (
                <ChevronRight className="w-4 h-4" />
              )}
            </button>
          )}
        </div>
      </div>

      {/* Children */}
      {isExpanded && node.children && node.children.length > 0 && (
        <div className="relative mt-8">
          {/* Vertical line */}
          <div className="absolute top-0 left-1/2 transform -translate-x-1/2 w-px h-8 bg-gray-300 dark:bg-slate-600" />
          
          <div className="flex gap-8 justify-center pt-8">
            {node.children.map((child, index) => (
              <div key={child.id} className="relative">
                {/* Horizontal connector */}
                {node.children!.length > 1 && (
                  <>
                    {index === 0 && (
                      <div className="absolute top-0 left-1/2 right-0 h-px bg-gray-300 dark:bg-slate-600" />
                    )}
                    {index === node.children!.length - 1 && (
                      <div className="absolute top-0 left-0 right-1/2 h-px bg-gray-300 dark:bg-slate-600" />
                    )}
                    {index > 0 && index < node.children!.length - 1 && (
                      <div className="absolute top-0 left-0 right-0 h-px bg-gray-300 dark:bg-slate-600" />
                    )}
                    {/* Vertical line to card */}
                    <div className="absolute top-0 left-1/2 transform -translate-x-1/2 w-px h-8 bg-gray-300 dark:bg-slate-600" />
                  </>
                )}
                
                <div className="pt-8">
                  <OrgNodeCard node={child} level={level + 1} />
                </div>
              </div>
            ))}
          </div>
        </div>
      )}
    </div>
  );
}

export function Organigram() {
  const [viewMode, setViewMode] = useState<'tree' | 'list'>('tree');

  const departments = [
    { name: 'Tecnología', count: 68, color: 'bg-blue-500' },
    { name: 'Ventas', count: 52, color: 'bg-green-500' },
    { name: 'Operaciones', count: 45, color: 'bg-purple-500' },
    { name: 'Marketing', count: 34, color: 'bg-orange-500' },
    { name: 'Finanzas', count: 31, color: 'bg-yellow-500' },
    { name: 'RRHH', count: 18, color: 'bg-pink-500' },
  ];

  return (
    <div className="space-y-6">
      {/* Header */}
      <div className="flex items-center justify-between">
        <div>
          <h2 className="text-gray-900 dark:text-white text-2xl">Organigrama</h2>
          <p className="text-gray-500 dark:text-gray-400 text-sm mt-1">
            Estructura organizacional de la empresa
          </p>
        </div>
        
        <div className="flex gap-2">
          <button
            onClick={() => setViewMode('tree')}
            className={`px-4 py-2 rounded-lg transition-colors ${
              viewMode === 'tree'
                ? 'bg-indigo-600 text-white'
                : 'bg-gray-100 dark:bg-slate-700 text-gray-600 dark:text-gray-400'
            }`}
          >
            Vista Árbol
          </button>
          <button
            onClick={() => setViewMode('list')}
            className={`px-4 py-2 rounded-lg transition-colors ${
              viewMode === 'list'
                ? 'bg-indigo-600 text-white'
                : 'bg-gray-100 dark:bg-slate-700 text-gray-600 dark:text-gray-400'
            }`}
          >
            Vista Lista
          </button>
        </div>
      </div>

      {/* Department Stats */}
      <div className="grid grid-cols-2 md:grid-cols-3 lg:grid-cols-6 gap-4">
        {departments.map((dept) => (
          <div
            key={dept.name}
            className="bg-white dark:bg-slate-800 rounded-xl p-4 border border-gray-200 dark:border-slate-700"
          >
            <div className="flex items-center gap-2 mb-2">
              <div className={`w-3 h-3 rounded-full ${dept.color}`} />
              <p className="text-sm text-gray-600 dark:text-gray-400">{dept.name}</p>
            </div>
            <p className="text-2xl text-gray-900 dark:text-white">{dept.count}</p>
          </div>
        ))}
      </div>

      {/* Organigram View */}
      {viewMode === 'tree' ? (
        <div className="bg-white dark:bg-slate-800 rounded-xl p-8 border border-gray-200 dark:border-slate-700 overflow-x-auto">
          <div className="min-w-max flex justify-center">
            <OrgNodeCard node={orgData} />
          </div>
        </div>
      ) : (
        <div className="bg-white dark:bg-slate-800 rounded-xl p-6 border border-gray-200 dark:border-slate-700">
          <div className="space-y-4">
            {/* This would be a flat list view - simplified for this example */}
            <p className="text-gray-500 dark:text-gray-400 text-center py-8">
              Vista de lista en desarrollo
            </p>
          </div>
        </div>
      )}
    </div>
  );
}
