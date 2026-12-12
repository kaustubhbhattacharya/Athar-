import React from 'react';
import { AppProvider, useApp } from './context/AppContext';
import { BottomNav } from './components/BottomNav';
import { PlaceDetailModal } from './components/PlaceDetailModal';
import { SavedDrawer } from './components/SavedDrawer';
import { ExploreView } from './views/ExploreView';
import { SouqView } from './views/SouqView';
import { GuideView } from './views/GuideView';
import { TripsView } from './views/TripsView';
import { SosView } from './views/SosView';

interface ErrorBoundaryState {
  error: Error | null;
}

class AppErrorBoundary extends React.Component<
  { children: React.ReactNode },
  ErrorBoundaryState
> {
  state: ErrorBoundaryState = { error: null };

  static getDerivedStateFromError(error: Error): ErrorBoundaryState {
    return { error };
  }

  render() {
    if (this.state.error) {
      return (
        <div className="min-h-dvh w-full flex items-center justify-center p-6 bg-[#EDE3D0] text-[#352B1D]">
          <div className="glass-panel rounded-3xl p-6 max-w-sm text-center space-y-3">
            <h1 className="text-lg font-bold">Athar | أثر</h1>
            <p className="text-xs text-[#6B5B44]">{this.state.error.message}</p>
            <button
              type="button"
              onClick={() => window.location.reload()}
              className="gold-pill rounded-full px-5 py-2 text-xs font-bold"
            >
              Reload
            </button>
          </div>
        </div>
      );
    }
    return this.props.children;
  }
}

const AtharShell: React.FC = () => {
  const { activeTab, selectedPoi, setSelectedPoi } = useApp();

  return (
    <div className="min-h-dvh w-full flex justify-center bg-[#E4D5BA]">
      {/* Mobile-first PWA frame: edge-to-edge on phones, centered sunlit glass canvas on desktop */}
      <main className="relative w-full max-w-[430px] min-h-dvh athar-shell-bg shadow-[0_0_60px_rgba(74,52,20,0.18)] overflow-x-hidden">
        {activeTab === 'explore' && <ExploreView />}
        {activeTab === 'souq' && <SouqView />}
        {activeTab === 'guide' && <GuideView />}
        {activeTab === 'trips' && <TripsView />}
        {activeTab === 'sos' && <SosView />}

        <BottomNav />

        {selectedPoi && (
          <PlaceDetailModal poi={selectedPoi} onClose={() => setSelectedPoi(null)} />
        )}

        <SavedDrawer />
      </main>
    </div>
  );
};

export function App() {
  return (
    <AppErrorBoundary>
      <AppProvider>
        <AtharShell />
      </AppProvider>
    </AppErrorBoundary>
  );
}

export default App;
