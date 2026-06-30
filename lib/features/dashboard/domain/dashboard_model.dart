class DashboardData {
  final int totalClientes;
  final int creditosActivos;
  final int creditosAprobados;
  final int creditosPendientes;
  final int creditosRechazados;
  final int pendientesSync;

  const DashboardData({
    this.totalClientes = 0,
    this.creditosActivos = 0,
    this.creditosAprobados = 0,
    this.creditosPendientes = 0,
    this.creditosRechazados = 0,
    this.pendientesSync = 0,
  });
}
