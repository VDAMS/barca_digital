import { useState } from 'react';
import { Target, TrendingUp, Award, Star, Plus, Eye } from 'lucide-react';

interface PerformanceReview {
  id: string;
  employee: string;
  avatar: string;
  position: string;
  department: string;
  period: string;
  overallScore: number;
  categories: {
    technical: number;
    communication: number;
    teamwork: number;
    leadership: number;
    productivity: number;
  };
  status: 'completed' | 'pending' | 'in-progress';
  reviewDate: string;
  reviewer: string;
}

const reviews: PerformanceReview[] = [
  {
    id: '1',
    employee: 'María González',
    avatar: 'MG',
    position: 'Senior Developer',
    department: 'Tecnología',
    period: 'Q4 2024',
    overallScore: 4.5,
    categories: {
      technical: 5,
      communication: 4,
      teamwork: 4.5,
      leadership: 4.5,
      productivity: 4.5,
    },
    status: 'completed',
    reviewDate: '2024-11-15',
    reviewer: 'Carlos Ruiz',
  },
  {
    id: '2',
    employee: 'Pedro Silva',
    avatar: 'PS',
    position: 'Sales Manager',
    department: 'Ventas',
    period: 'Q4 2024',
    overallScore: 4.8,
    categories: {
      technical: 4.5,
      communication: 5,
      teamwork: 5,
      leadership: 5,
      productivity: 4.5,
    },
    status: 'completed',
    reviewDate: '2024-11-20',
    reviewer: 'Ana Martínez',
  },
  {
    id: '3',
    employee: 'Laura Torres',
    avatar: 'LT',
    position: 'UX Designer',
    department: 'Diseño',
    period: 'Q4 2024',
    overallScore: 0,
    categories: {
      technical: 0,
      communication: 0,
      teamwork: 0,
      leadership: 0,
      productivity: 0,
    },
    status: 'pending',
    reviewDate: '',
    reviewer: '',
  },
  {
    id: '4',
    employee: 'Javier Moreno',
    avatar: 'JM',
    position: 'DevOps Engineer',
    department: 'Tecnología',
    period: 'Q4 2024',
    overallScore: 0,
    categories: {
      technical: 0,
      communication: 0,
      teamwork: 0,
      leadership: 0,
      productivity: 0,
    },
    status: 'in-progress',
    reviewDate: '',
    reviewer: 'Carlos Ruiz',
  },
];

export function Performance() {
  const [filterStatus, setFilterStatus] = useState<'all' | 'completed' | 'pending' | 'in-progress'>('all');

  const filteredReviews = reviews.filter(review => {
    return filterStatus === 'all' || review.status === filterStatus;
  });

  const stats = {
    avgScore: 4.65,
    completed: reviews.filter(r => r.status === 'completed').length,
    pending: reviews.filter(r => r.status === 'pending').length,
    topPerformers: reviews.filter(r => r.overallScore >= 4.5).length,
  };

  const getStatusColor = (status: string) => {
    switch (status) {
      case 'completed':
        return 'bg-green-100 dark:bg-green-900/30 text-green-700 dark:text-green-400';
      case 'pending':
        return 'bg-orange-100 dark:bg-orange-900/30 text-orange-700 dark:text-orange-400';
      case 'in-progress':
        return 'bg-blue-100 dark:bg-blue-900/30 text-blue-700 dark:text-blue-400';
      default:
        return 'bg-gray-100 dark:bg-gray-900/30 text-gray-700 dark:text-gray-400';
    }
  };

  const getStatusLabel = (status: string) => {
    switch (status) {
      case 'completed':
        return 'Completada';
      case 'pending':
        return 'Pendiente';
      case 'in-progress':
        return 'En progreso';
      default:
        return status;
    }
  };

  const renderStars = (score: number) => {
    return (
      <div className="flex gap-1">
        {[1, 2, 3, 4, 5].map((star) => (
          <Star
            key={star}
            className={`w-4 h-4 ${
              star <= score
                ? 'fill-yellow-400 text-yellow-400'
                : 'text-gray-300 dark:text-gray-600'
            }`}
          />
        ))}
      </div>
    );
  };

  return (
    <div className="space-y-6">
      {/* Header */}
      <div className="flex items-center justify-between">
        <div>
          <h2 className="text-gray-900 dark:text-white text-2xl">Evaluaciones de Desempeño</h2>
          <p className="text-gray-500 dark:text-gray-400 text-sm mt-1">
            Gestión de rendimiento y objetivos
          </p>
        </div>
        
        <button className="flex items-center gap-2 bg-indigo-600 hover:bg-indigo-700 text-white px-4 py-2 rounded-lg transition-colors">
          <Plus className="w-5 h-5" />
          Nueva Evaluación
        </button>
      </div>

      {/* Stats Cards */}
      <div className="grid grid-cols-1 md:grid-cols-4 gap-6">
        <div className="bg-white dark:bg-slate-800 rounded-xl p-6 border border-gray-200 dark:border-slate-700">
          <div className="flex items-start justify-between">
            <div>
              <p className="text-gray-500 dark:text-gray-400 text-sm">Puntuación Media</p>
              <p className="text-3xl text-indigo-600 dark:text-indigo-400 mt-2">{stats.avgScore}</p>
              <div className="mt-2">{renderStars(Math.round(stats.avgScore))}</div>
            </div>
            <div className="bg-indigo-100 dark:bg-indigo-900/40 p-3 rounded-lg">
              <Target className="w-6 h-6 text-indigo-600 dark:text-indigo-400" />
            </div>
          </div>
        </div>

        <div className="bg-white dark:bg-slate-800 rounded-xl p-6 border border-gray-200 dark:border-slate-700">
          <div className="flex items-start justify-between">
            <div>
              <p className="text-gray-500 dark:text-gray-400 text-sm">Completadas</p>
              <p className="text-3xl text-green-600 dark:text-green-400 mt-2">{stats.completed}</p>
              <p className="text-xs text-gray-500 dark:text-gray-400 mt-2">Este trimestre</p>
            </div>
            <div className="bg-green-100 dark:bg-green-900/40 p-3 rounded-lg">
              <TrendingUp className="w-6 h-6 text-green-600 dark:text-green-400" />
            </div>
          </div>
        </div>

        <div className="bg-white dark:bg-slate-800 rounded-xl p-6 border border-gray-200 dark:border-slate-700">
          <div className="flex items-start justify-between">
            <div>
              <p className="text-gray-500 dark:text-gray-400 text-sm">Pendientes</p>
              <p className="text-3xl text-orange-600 dark:text-orange-400 mt-2">{stats.pending}</p>
              <p className="text-xs text-gray-500 dark:text-gray-400 mt-2">Por revisar</p>
            </div>
            <div className="bg-orange-100 dark:bg-orange-900/40 p-3 rounded-lg">
              <Target className="w-6 h-6 text-orange-600 dark:text-orange-400" />
            </div>
          </div>
        </div>

        <div className="bg-white dark:bg-slate-800 rounded-xl p-6 border border-gray-200 dark:border-slate-700">
          <div className="flex items-start justify-between">
            <div>
              <p className="text-gray-500 dark:text-gray-400 text-sm">Top Performers</p>
              <p className="text-3xl text-yellow-600 dark:text-yellow-400 mt-2">{stats.topPerformers}</p>
              <p className="text-xs text-gray-500 dark:text-gray-400 mt-2">≥ 4.5 puntos</p>
            </div>
            <div className="bg-yellow-100 dark:bg-yellow-900/40 p-3 rounded-lg">
              <Award className="w-6 h-6 text-yellow-600 dark:text-yellow-400" />
            </div>
          </div>
        </div>
      </div>

      {/* Filters */}
      <div className="bg-white dark:bg-slate-800 rounded-xl p-4 border border-gray-200 dark:border-slate-700">
        <div className="flex gap-2">
          <button
            onClick={() => setFilterStatus('all')}
            className={`px-4 py-2 rounded-lg transition-colors ${
              filterStatus === 'all'
                ? 'bg-indigo-100 dark:bg-indigo-900/30 text-indigo-600 dark:text-indigo-400'
                : 'bg-gray-100 dark:bg-slate-700 text-gray-600 dark:text-gray-400'
            }`}
          >
            Todas
          </button>
          <button
            onClick={() => setFilterStatus('completed')}
            className={`px-4 py-2 rounded-lg transition-colors ${
              filterStatus === 'completed'
                ? 'bg-green-100 dark:bg-green-900/30 text-green-600 dark:text-green-400'
                : 'bg-gray-100 dark:bg-slate-700 text-gray-600 dark:text-gray-400'
            }`}
          >
            Completadas
          </button>
          <button
            onClick={() => setFilterStatus('in-progress')}
            className={`px-4 py-2 rounded-lg transition-colors ${
              filterStatus === 'in-progress'
                ? 'bg-blue-100 dark:bg-blue-900/30 text-blue-600 dark:text-blue-400'
                : 'bg-gray-100 dark:bg-slate-700 text-gray-600 dark:text-gray-400'
            }`}
          >
            En Progreso
          </button>
          <button
            onClick={() => setFilterStatus('pending')}
            className={`px-4 py-2 rounded-lg transition-colors ${
              filterStatus === 'pending'
                ? 'bg-orange-100 dark:bg-orange-900/30 text-orange-600 dark:text-orange-400'
                : 'bg-gray-100 dark:bg-slate-700 text-gray-600 dark:text-gray-400'
            }`}
          >
            Pendientes
          </button>
        </div>
      </div>

      {/* Reviews List */}
      <div className="space-y-4">
        {filteredReviews.map((review) => (
          <div
            key={review.id}
            className="bg-white dark:bg-slate-800 rounded-xl p-6 border border-gray-200 dark:border-slate-700 hover:shadow-lg transition-all"
          >
            <div className="flex items-start justify-between">
              <div className="flex items-start gap-4 flex-1">
                <div className="w-16 h-16 bg-gradient-to-br from-indigo-500 to-purple-500 rounded-full flex items-center justify-center text-white text-xl flex-shrink-0">
                  {review.avatar}
                </div>
                
                <div className="flex-1">
                  <div className="flex items-center gap-3 mb-2">
                    <h3 className="text-gray-900 dark:text-white text-lg">{review.employee}</h3>
                    <span className={`inline-block px-3 py-1 rounded-full text-xs ${getStatusColor(review.status)}`}>
                      {getStatusLabel(review.status)}
                    </span>
                  </div>
                  
                  <div className="flex items-center gap-4 text-sm text-gray-500 dark:text-gray-400 mb-4">
                    <span>{review.position}</span>
                    <span>•</span>
                    <span>{review.department}</span>
                    <span>•</span>
                    <span>{review.period}</span>
                  </div>

                  {review.status === 'completed' && (
                    <>
                      <div className="flex items-center gap-4 mb-4">
                        <div className="flex items-center gap-2">
                          <span className="text-sm text-gray-500 dark:text-gray-400">Puntuación:</span>
                          <span className="text-2xl text-indigo-600 dark:text-indigo-400">
                            {review.overallScore}
                          </span>
                          {renderStars(Math.round(review.overallScore))}
                        </div>
                      </div>

                      <div className="grid grid-cols-2 md:grid-cols-5 gap-4">
                        <div className="bg-gray-50 dark:bg-slate-900 p-3 rounded-lg">
                          <p className="text-xs text-gray-500 dark:text-gray-400 mb-1">Técnico</p>
                          <div className="flex items-center gap-2">
                            <span className="text-gray-900 dark:text-white">{review.categories.technical}</span>
                            {renderStars(review.categories.technical)}
                          </div>
                        </div>
                        <div className="bg-gray-50 dark:bg-slate-900 p-3 rounded-lg">
                          <p className="text-xs text-gray-500 dark:text-gray-400 mb-1">Comunicación</p>
                          <div className="flex items-center gap-2">
                            <span className="text-gray-900 dark:text-white">{review.categories.communication}</span>
                            {renderStars(review.categories.communication)}
                          </div>
                        </div>
                        <div className="bg-gray-50 dark:bg-slate-900 p-3 rounded-lg">
                          <p className="text-xs text-gray-500 dark:text-gray-400 mb-1">Trabajo en equipo</p>
                          <div className="flex items-center gap-2">
                            <span className="text-gray-900 dark:text-white">{review.categories.teamwork}</span>
                            {renderStars(review.categories.teamwork)}
                          </div>
                        </div>
                        <div className="bg-gray-50 dark:bg-slate-900 p-3 rounded-lg">
                          <p className="text-xs text-gray-500 dark:text-gray-400 mb-1">Liderazgo</p>
                          <div className="flex items-center gap-2">
                            <span className="text-gray-900 dark:text-white">{review.categories.leadership}</span>
                            {renderStars(review.categories.leadership)}
                          </div>
                        </div>
                        <div className="bg-gray-50 dark:bg-slate-900 p-3 rounded-lg">
                          <p className="text-xs text-gray-500 dark:text-gray-400 mb-1">Productividad</p>
                          <div className="flex items-center gap-2">
                            <span className="text-gray-900 dark:text-white">{review.categories.productivity}</span>
                            {renderStars(review.categories.productivity)}
                          </div>
                        </div>
                      </div>

                      <div className="mt-4 text-xs text-gray-500 dark:text-gray-400">
                        Evaluado por {review.reviewer} • {new Date(review.reviewDate).toLocaleDateString('es-ES')}
                      </div>
                    </>
                  )}

                  {review.status === 'pending' && (
                    <p className="text-sm text-gray-500 dark:text-gray-400">
                      Evaluación pendiente de completar
                    </p>
                  )}

                  {review.status === 'in-progress' && (
                    <p className="text-sm text-gray-500 dark:text-gray-400">
                      Evaluación en progreso por {review.reviewer}
                    </p>
                  )}
                </div>
              </div>

              <div className="flex gap-2">
                {review.status === 'completed' && (
                  <button className="p-2 hover:bg-gray-100 dark:hover:bg-slate-700 rounded-lg transition-colors">
                    <Eye className="w-5 h-5 text-gray-600 dark:text-gray-400" />
                  </button>
                )}
                {review.status !== 'completed' && (
                  <button className="px-4 py-2 bg-indigo-600 hover:bg-indigo-700 text-white rounded-lg transition-colors">
                    {review.status === 'pending' ? 'Iniciar' : 'Continuar'}
                  </button>
                )}
              </div>
            </div>
          </div>
        ))}
      </div>
    </div>
  );
}
