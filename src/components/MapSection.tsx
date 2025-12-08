import { useState } from 'react';
import { MapPin, AlertTriangle, Users } from 'lucide-react';

const mapMarkers = [
  { id: 1, lat: -34.6037, lng: -58.3816, type: 'crew', count: 3, city: 'Buenos Aires' },
  { id: 2, lat: -31.4201, lng: -64.1888, type: 'crew', count: 2, city: 'Córdoba' },
  { id: 3, lat: -32.8895, lng: -68.8458, type: 'alert', count: 1, city: 'Mendoza' },
  { id: 4, lat: -26.8083, lng: -65.2176, type: 'crew', count: 1, city: 'Tucumán' },
];

export function MapSection() {
  const [activeFilter, setActiveFilter] = useState<'all' | 'spot'>('all');

  return (
    <div className="bg-white dark:bg-slate-800 rounded-xl border border-gray-200 dark:border-slate-700 overflow-hidden">
      {/* Map Header */}
      <div className="p-6 border-b border-gray-200 dark:border-slate-700 flex items-center justify-between">
        <div>
          <h3 className="text-gray-900 dark:text-white text-lg">Mapa Operativo en Tiempo Real</h3>
          <p className="text-gray-500 dark:text-gray-400 text-sm mt-1">
            Visualización geográfica de cuadrillas y alertas
          </p>
        </div>
        
        <div className="flex gap-2">
          <button
            onClick={() => setActiveFilter('all')}
            className={`px-4 py-2 rounded-lg transition-all ${
              activeFilter === 'all'
                ? 'bg-cyan-500 text-white'
                : 'bg-gray-100 dark:bg-slate-700 text-gray-600 dark:text-gray-400'
            }`}
          >
            Todos
          </button>
          <button
            onClick={() => setActiveFilter('spot')}
            className={`px-4 py-2 rounded-lg transition-all ${
              activeFilter === 'spot'
                ? 'bg-red-500 text-white'
                : 'bg-gray-100 dark:bg-slate-700 text-gray-600 dark:text-gray-400'
            }`}
          >
            SPOT
          </button>
        </div>
      </div>

      {/* Map Container */}
      <div className="relative bg-gradient-to-br from-gray-100 to-gray-200 dark:from-slate-900 dark:to-slate-800 h-96">
        {/* Simplified Argentina Map Illustration */}
        <div className="absolute inset-0 flex items-center justify-center">
          <div className="relative w-full h-full max-w-2xl mx-auto">
            {/* Map Background */}
            <div className="absolute inset-0 opacity-20 dark:opacity-10">
              <svg viewBox="0 0 400 600" className="w-full h-full">
                <path
                  d="M200,50 L220,80 L240,120 L245,160 L240,200 L230,250 L220,300 L210,350 L200,400 L190,450 L180,500 L170,540 L160,560 L150,50 L160,80 L170,120 L180,160 L190,200 L200,50"
                  fill="currentColor"
                  className="text-gray-400 dark:text-slate-600"
                />
              </svg>
            </div>

            {/* Map Markers */}
            {mapMarkers.map((marker, index) => {
              const shouldShow = activeFilter === 'all' || (activeFilter === 'spot' && marker.type === 'alert');
              
              if (!shouldShow) return null;

              return (
                <div
                  key={marker.id}
                  className="absolute transform -translate-x-1/2 -translate-y-1/2 animate-pulse"
                  style={{
                    left: `${30 + index * 15}%`,
                    top: `${30 + index * 12}%`,
                  }}
                >
                  <div className="relative">
                    {/* Marker Pin */}
                    <div
                      className={`w-12 h-12 rounded-full flex items-center justify-center shadow-lg border-4 ${
                        marker.type === 'alert'
                          ? 'bg-red-500 border-red-300'
                          : 'bg-cyan-500 border-cyan-300'
                      }`}
                    >
                      {marker.type === 'alert' ? (
                        <AlertTriangle className="w-6 h-6 text-white" />
                      ) : (
                        <Users className="w-6 h-6 text-white" />
                      )}
                    </div>

                    {/* Counter Badge */}
                    <div className="absolute -top-1 -right-1 bg-white dark:bg-slate-800 border-2 border-gray-200 dark:border-slate-600 rounded-full w-6 h-6 flex items-center justify-center">
                      <span className="text-xs text-gray-900 dark:text-white">
                        {marker.count}
                      </span>
                    </div>

                    {/* City Label */}
                    <div className="absolute top-14 left-1/2 transform -translate-x-1/2 whitespace-nowrap">
                      <span className="bg-white dark:bg-slate-800 px-2 py-1 rounded text-xs text-gray-700 dark:text-gray-300 shadow-md border border-gray-200 dark:border-slate-700">
                        {marker.city}
                      </span>
                    </div>
                  </div>
                </div>
              );
            })}
          </div>
        </div>

        {/* Map Legend */}
        <div className="absolute bottom-4 left-4 bg-white dark:bg-slate-800 rounded-lg p-4 shadow-lg border border-gray-200 dark:border-slate-700">
          <div className="space-y-2">
            <div className="flex items-center gap-2">
              <div className="w-4 h-4 bg-cyan-500 rounded-full"></div>
              <span className="text-sm text-gray-700 dark:text-gray-300">Cuadrillas</span>
            </div>
            <div className="flex items-center gap-2">
              <div className="w-4 h-4 bg-red-500 rounded-full"></div>
              <span className="text-sm text-gray-700 dark:text-gray-300">Alertas SPOT</span>
            </div>
          </div>
        </div>

        {/* Map Stats Overlay */}
        <div className="absolute top-4 right-4 bg-white dark:bg-slate-800 rounded-lg p-4 shadow-lg border border-gray-200 dark:border-slate-700">
          <div className="flex items-center gap-3">
            <MapPin className="w-5 h-5 text-cyan-500" />
            <div>
              <p className="text-xs text-gray-500 dark:text-gray-400">Ubicaciones Activas</p>
              <p className="text-gray-900 dark:text-white">{mapMarkers.length}</p>
            </div>
          </div>
        </div>
      </div>
    </div>
  );
}
